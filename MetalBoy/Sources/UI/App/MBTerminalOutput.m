#import "MBTerminalOutput.h"
#import <fcntl.h>
#import <libproc.h>
#import <paths.h>
#import <stdio.h>
#import <stdlib.h>
#import <sys/stat.h>
#import <sys/sysctl.h>
#import <time.h>
#import <unistd.h>

NS_ASSUME_NONNULL_BEGIN

/// `open` の実行(Enter の入力)からアプリの起動までに許す秒数
static const time_t kLaunchInputWindow = 10;

static BOOL IsNullDevice(int fd) {
    struct stat target, null;
    return fstat(fd, &target) == 0 && stat(_PATH_DEVNULL, &null) == 0
        && S_ISCHR(target.st_mode) && target.st_rdev == null.st_rdev;
}

static BOOL IsWorkingDirectory(pid_t pid, const struct stat *directory) {
    struct proc_vnodepathinfo info;
    if (proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, sizeof(info)) != (int)sizeof(info)) return NO;
    struct stat current;
    return stat(info.pvi_cdir.vip_path, &current) == 0
        && current.st_dev == directory->st_dev && current.st_ino == directory->st_ino;
}

/// `open` はアプリの開始前に終了するため、親子関係からは端末をたどれない。
/// 引き継いだ PWD で前面のプロセスが動いている端末のうち、最後に入力されたものを選ぶ。
static NSString *_Nullable LaunchingTerminalPath(void) {
    const char *pwd = getenv("PWD");
    struct stat directory;
    // TERM は Finder や Dock からの起動では設定されない
    if (getenv("TERM") == NULL || pwd == NULL || stat(pwd, &directory) != 0) return nil;

    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_UID, (int)getuid()};
    size_t size = 0;
    if (sysctl(mib, 4, NULL, &size, NULL, 0) != 0) return nil;
    size += 32 * sizeof(struct kinfo_proc); // 取得までの間に増えるプロセスの分
    NSMutableData *buffer = [NSMutableData dataWithLength:size];
    if (sysctl(mib, 4, buffer.mutableBytes, &size, NULL, 0) != 0) return nil;

    const struct kinfo_proc *processes = buffer.bytes;
    time_t latestInput = time(NULL) - kLaunchInputWindow;
    NSString *result = nil;
    for (size_t i = 0; i < size / sizeof(struct kinfo_proc); i++) {
        const struct eproc *info = &processes[i].kp_eproc;
        if (info->e_tdev == NODEV || info->e_pgid != info->e_tpgid) continue;
        const char *name = devname(info->e_tdev, S_IFCHR);
        if (name == NULL) continue;
        NSString *path = [NSString stringWithFormat:@"%s%s", _PATH_DEV, name];
        struct stat terminal;
        // 端末の atime は最後に入力が読まれた時刻
        if (stat(path.fileSystemRepresentation, &terminal) != 0 || terminal.st_atime <= latestInput) continue;
        if (!IsWorkingDirectory(processes[i].kp_proc.p_pid, &directory)) continue;
        latestInput = terminal.st_atime;
        result = path;
    }
    return result;
}

void MBAttachOutputToLaunchingTerminal(void) {
    // `open` や Finder からの起動では、親が launchd(PID 1)、出力先が /dev/null になる
    BOOL attachOutput = IsNullDevice(STDOUT_FILENO);
    BOOL attachError = IsNullDevice(STDERR_FILENO);
    if (getppid() != 1 || (!attachOutput && !attachError)) return;

    NSString *path = LaunchingTerminalPath();
    if (path == nil) return;
    int fd = open(path.fileSystemRepresentation, O_WRONLY | O_NOCTTY | O_NONBLOCK);
    if (fd < 0) return;
    // 先に表示されたプロンプトの行に続けて書かないようにする
    (void)write(fd, "\n", 1);
    if (attachOutput) dup2(fd, STDOUT_FILENO);
    if (attachError) dup2(fd, STDERR_FILENO);
    close(fd);
}

NS_ASSUME_NONNULL_END
