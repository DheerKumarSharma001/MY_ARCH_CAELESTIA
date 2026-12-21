#define _GNU_SOURCE
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <pwd.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static int is_digits_only(const char *s) {
    if (!s || !*s)
        return 0;
    for (const char *p = s; *p; ++p) {
        if (!isdigit((unsigned char)*p))
            return 0;
    }
    return 1;
}

static int scan_fuzzel_procs(int send_sigterm) {
    DIR *proc = opendir("/proc");
    if (!proc)
        return 0;

    int found = 0;
    struct dirent *ent;
    char path[300];
    char comm[64];

    while ((ent = readdir(proc)) != NULL) {
        if (!is_digits_only(ent->d_name))
            continue;
        snprintf(path, sizeof(path), "/proc/%s/comm", ent->d_name);
        int fd = open(path, O_RDONLY);
        if (fd < 0)
            continue;
        ssize_t n = read(fd, comm, sizeof(comm) - 1);
        close(fd);
        if (n <= 0)
            continue;
        comm[n] = '\0';
        char *nl = strchr(comm, '\n');
        if (nl)
            *nl = '\0';
        if (strcmp(comm, "fuzzel") == 0) {
            if (!send_sigterm) {
                found = 1;
                break;
            }
            pid_t pid = (pid_t)strtol(ent->d_name, NULL, 10);
            if (pid > 0 && kill(pid, SIGTERM) == 0)
                found = 1;
        }
    }
    closedir(proc);
    return found;
}

static void kill_other_fuzzel_and_wait(void) {
    if (!scan_fuzzel_procs(1))
        return;
    for (int i = 0; i < 40; ++i) {
        if (!scan_fuzzel_procs(0))
            return;
        usleep(5000);
    }
}

static int run_sync(const char *exe_path) {
    pid_t pid = fork();
    if (pid < 0)
        return -1;
    if (pid == 0) {
        char *const argv[] = {(char *)exe_path, NULL};
        execvp(exe_path, argv);
        _exit(127);
    }
    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR)
        ;
    return (WIFEXITED(status) && WEXITSTATUS(status) == 0) ? 0 : -1;
}

static void spawn_detached(const char *cwd, char *const argv[], int lock_fd_to_close) {
    pid_t pid = fork();
    if (pid != 0)
        return;

    setsid();
    if (lock_fd_to_close >= 0)
        close(lock_fd_to_close);

    int devnull = open("/dev/null", O_RDWR);
    if (devnull >= 0) {
        dup2(devnull, STDIN_FILENO);
        dup2(devnull, STDOUT_FILENO);
        dup2(devnull, STDERR_FILENO);
        if (devnull > STDERR_FILENO)
            close(devnull);
    }

    if (cwd && *cwd) {
        if (chdir(cwd) != 0) {
            /* ignore */
        }
    }
    execvp(argv[0], argv);
    _exit(127);
}

static int cache_missing(const char *payload_path, const char *actions_path) {
    struct stat st_p, st_a;
    return stat(payload_path, &st_p) != 0 || stat(actions_path, &st_a) != 0 || st_p.st_size == 0 || st_a.st_size == 0;
}

static int cache_needs_refresh(const char *payload_path, const char *actions_path, const char *home, time_t *out_age) {
    struct stat st_p, st_a;
    if (stat(payload_path, &st_p) != 0 || stat(actions_path, &st_a) != 0 || st_p.st_size == 0 || st_a.st_size == 0) {
        if (out_age)
            *out_age = 0;
        return 1;
    }

    time_t now = time(NULL);
    if (out_age)
        *out_age = now - st_p.st_mtime;

    static const char *const rel_dirs[] = {
        "Downloads",
        "Documents",
        "Desktop",
        "Pictures",
        ".local/share/applications",
    };

    char dir_path[1024];
    struct stat st_d;
    for (size_t i = 0; i < sizeof(rel_dirs) / sizeof(rel_dirs[0]); ++i) {
        snprintf(dir_path, sizeof(dir_path), "%s/%s", home, rel_dirs[i]);
        if (stat(dir_path, &st_d) == 0 && st_d.st_mtime > st_p.st_mtime)
            return 1;
    }
    if (stat("/usr/share/applications", &st_d) == 0 && st_d.st_mtime > st_p.st_mtime)
        return 1;

    return 0;
}

int main(void) {
    const char *home = getenv("HOME");
    if (!home || !*home) {
        struct passwd *pw = getpwuid(getuid());
        home = (pw && pw->pw_dir && *pw->pw_dir) ? pw->pw_dir : "/tmp";
    }
    const char *runtime_dir = getenv("XDG_RUNTIME_DIR");
    if (!runtime_dir)
        runtime_dir = "/tmp";
    const char *cache_home = getenv("XDG_CACHE_HOME");

    char lock_path[512];
    char idx_lock_path[512];
    char payload_path[512];
    char actions_path[512];
    char indexer_path[512];

    snprintf(lock_path, sizeof(lock_path), "%s/filesearch.lock", runtime_dir);
    snprintf(idx_lock_path, sizeof(idx_lock_path), "%s/filesearch-index.lock", runtime_dir);
    if (cache_home && *cache_home) {
        snprintf(payload_path, sizeof(payload_path), "%s/caelestia/spotlight/payload.txt", cache_home);
        snprintf(actions_path, sizeof(actions_path), "%s/caelestia/spotlight/actions.tsv", cache_home);
    } else {
        snprintf(payload_path, sizeof(payload_path), "%s/.cache/caelestia/spotlight/payload.txt", home);
        snprintf(actions_path, sizeof(actions_path), "%s/.cache/caelestia/spotlight/actions.tsv", home);
    }
    snprintf(indexer_path, sizeof(indexer_path), "%s/.local/bin/filesearch-index", home);

    int lock_fd = open(lock_path, O_CREAT | O_RDWR, 0600);
    if (lock_fd < 0)
        return 1;

    if (flock(lock_fd, LOCK_EX | LOCK_NB) != 0) {
        if (errno == EWOULDBLOCK || errno == EAGAIN) {
            scan_fuzzel_procs(1);
            close(lock_fd);
            return 0;
        }
    }

    kill_other_fuzzel_and_wait();

    time_t cache_age = 0;
    int needs_refresh = cache_needs_refresh(payload_path, actions_path, home, &cache_age);
    if (cache_missing(payload_path, actions_path)) {
        if (run_sync(indexer_path) != 0) {
            close(lock_fd);
            return 1;
        }
        cache_age = 0;
        needs_refresh = 0;
    }

    int idx_lock_fd = open(idx_lock_path, O_CREAT | O_RDWR, 0600);
    if (idx_lock_fd >= 0)
        flock(idx_lock_fd, LOCK_SH);

    int payload_fd = open(payload_path, O_RDONLY);
    FILE *actions_fp = fopen(actions_path, "r");

    if (idx_lock_fd >= 0) {
        flock(idx_lock_fd, LOCK_UN);
        close(idx_lock_fd);
    }

    if (payload_fd < 0 || !actions_fp) {
        if (payload_fd >= 0)
            close(payload_fd);
        if (actions_fp)
            fclose(actions_fp);
        close(lock_fd);
        return 1;
    }

    int out_pipe[2];
    if (pipe(out_pipe) != 0) {
        close(payload_fd);
        fclose(actions_fp);
        close(lock_fd);
        return 1;
    }

    pid_t fpid = fork();
    if (fpid < 0) {
        close(out_pipe[0]);
        close(out_pipe[1]);
        close(payload_fd);
        fclose(actions_fp);
        close(lock_fd);
        return 1;
    }

    if (fpid == 0) {
        dup2(payload_fd, STDIN_FILENO);
        dup2(out_pipe[1], STDOUT_FILENO);
        close(payload_fd);
        close(out_pipe[0]);
        close(out_pipe[1]);
        fclose(actions_fp);
        close(lock_fd);

        char *const fuzzel_argv[] = {
            "fuzzel",
            "--dmenu",
            "--prompt=\U000f0349   ",
            "--placeholder=Search apps & files\u2026",
            "--width=56",
            "--lines=10",
            "--minimal-lines",
            "--match-mode=fzf",
            "--with-nth=1",
            "--match-nth={1..2}",
            "--index",
            "--only-match",
            "--override=inner-pad=14",
            "--override=line-height=26",
            NULL,
        };
        execvp("fuzzel", fuzzel_argv);
        _exit(127);
    }

    close(payload_fd);
    close(out_pipe[1]);

    char sel_buf[64];
    size_t total = 0;
    ssize_t r;
    while (total + 1 < sizeof(sel_buf) &&
           (r = read(out_pipe[0], sel_buf + total, sizeof(sel_buf) - 1 - total)) > 0) {
        total += (size_t)r;
    }
    close(out_pipe[0]);
    sel_buf[total] = '\0';

    int fstatus = 0;
    while (waitpid(fpid, &fstatus, 0) < 0 && errno == EINTR)
        ;

    if (!WIFEXITED(fstatus) || WEXITSTATUS(fstatus) != 0) {
        fclose(actions_fp);
        if (WIFEXITED(fstatus) && (needs_refresh || cache_age > 15)) {
            char *const bg_argv[] = {indexer_path, NULL};
            spawn_detached(home, bg_argv, lock_fd);
        }
        close(lock_fd);
        return 0;
    }

    char *end_trim = sel_buf + strlen(sel_buf);
    while (end_trim > sel_buf && isspace((unsigned char)end_trim[-1]))
        *--end_trim = '\0';

    if (!is_digits_only(sel_buf)) {
        fclose(actions_fp);
        close(lock_fd);
        return 0;
    }

    long target_idx = strtol(sel_buf, NULL, 10);
    if (target_idx < 0) {
        fclose(actions_fp);
        close(lock_fd);
        return 0;
    }

    char *line = NULL;
    size_t cap = 0;
    long cur_idx = 0;
    int found = 0;
    ssize_t llen;
    while ((llen = getline(&line, &cap, actions_fp)) != -1) {
        if (cur_idx == target_idx) {
            if (llen > 0 && line[llen - 1] == '\n')
                line[llen - 1] = '\0';
            found = 1;
            break;
        }
        cur_idx++;
    }
    fclose(actions_fp);

    if (!found || !line) {
        free(line);
        close(lock_fd);
        return 0;
    }

    char *fields[128];
    int nf = 0;
    char *cursor = line;
    while (cursor && nf < 127) {
        fields[nf++] = cursor;
        char *tab = strchr(cursor, '\t');
        if (!tab)
            break;
        *tab = '\0';
        cursor = tab + 1;
    }
    fields[nf] = NULL;

    if (nf >= 3) {
        const char *kind = fields[0];
        char *key = fields[1];

        if (strcmp(kind, "path") == 0) {
            char *const cmd[] = {"xdg-open", fields[2], NULL};
            spawn_detached(home, cmd, lock_fd);
        } else if (strcmp(kind, "gio") == 0) {
            char *const cmd[] = {"gio", "launch", fields[2], NULL};
            spawn_detached(home, cmd, lock_fd);
        } else if (strcmp(kind, "gtk") == 0) {
            char *const cmd[] = {"gtk-launch", fields[2], NULL};
            spawn_detached(home, cmd, lock_fd);
        } else if (strcmp(kind, "term") == 0 && nf >= 4) {
            const char *cwd = fields[2];
            char *cmd[128];
            int k = 0;
            cmd[k++] = "foot";
            cmd[k++] = "-e";
            for (int i = 3; i < nf && k < 127; ++i)
                cmd[k++] = fields[i];
            cmd[k] = NULL;
            spawn_detached(cwd, cmd, lock_fd);
        }

        char *const rec_argv[] = {indexer_path, "--record", key, NULL};
        spawn_detached(home, rec_argv, lock_fd);
    }

    free(line);
    close(lock_fd);
    return 0;
}
