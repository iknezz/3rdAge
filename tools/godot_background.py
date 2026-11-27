import ctypes
import os
import subprocess
import sys
import threading
import time
from ctypes import wintypes

GODOT = os.environ.get("GODOT", r"D:\Godot\Godot_v4.7.2-stable_win64.exe")
CREATE_NO_WINDOW = 0x08000000
SNAPSHOT_PROCESSES = 0x00000002
WATCH_SECONDS = 12.0
POLL_SECONDS = 0.05
SW_SHOWNOACTIVATE = 4
HWND_BOTTOM = 1
SWP_FLAGS = 0x0001 | 0x0002 | 0x0010
KILL_ON_JOB_CLOSE = 0x2000
LOCK_FOREGROUND = 1
UNLOCK_FOREGROUND = 2
EXTENDED_LIMIT_INFORMATION = 9

user32 = ctypes.WinDLL("user32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
user32.GetForegroundWindow.restype = wintypes.HWND
user32.SetForegroundWindow.argtypes = [wintypes.HWND]
user32.SetWindowPos.argtypes = [wintypes.HWND, wintypes.HWND, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, wintypes.UINT]
user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
user32.IsWindowVisible.argtypes = [wintypes.HWND]
user32.LockSetForegroundWindow.argtypes = [wintypes.UINT]
kernel32.CreateJobObjectW.restype = wintypes.HANDLE
kernel32.CreateJobObjectW.argtypes = [ctypes.c_void_p, wintypes.LPCWSTR]
kernel32.SetInformationJobObject.argtypes = [wintypes.HANDLE, ctypes.c_int, ctypes.c_void_p, wintypes.DWORD]
kernel32.AssignProcessToJobObject.argtypes = [wintypes.HANDLE, wintypes.HANDLE]
kernel32.CreateToolhelp32Snapshot.restype = wintypes.HANDLE
kernel32.CreateToolhelp32Snapshot.argtypes = [wintypes.DWORD, wintypes.DWORD]
kernel32.Process32FirstW.argtypes = [wintypes.HANDLE, ctypes.c_void_p]
kernel32.Process32NextW.argtypes = [wintypes.HANDLE, ctypes.c_void_p]
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
ENUM_PROC = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)


class ProcessEntry(ctypes.Structure):
    _fields_ = [
        ("dwSize", wintypes.DWORD),
        ("cntUsage", wintypes.DWORD),
        ("th32ProcessID", wintypes.DWORD),
        ("th32DefaultHeapID", ctypes.c_size_t),
        ("th32ModuleID", wintypes.DWORD),
        ("cntThreads", wintypes.DWORD),
        ("th32ParentProcessID", wintypes.DWORD),
        ("pcPriClassBase", ctypes.c_long),
        ("dwFlags", wintypes.DWORD),
        ("szExeFile", ctypes.c_wchar * 260),
    ]


class IoCounters(ctypes.Structure):
    _fields_ = [(name, ctypes.c_ulonglong) for name in (
        "ReadOperationCount", "WriteOperationCount", "OtherOperationCount",
        "ReadTransferCount", "WriteTransferCount", "OtherTransferCount")]


class BasicLimits(ctypes.Structure):
    _fields_ = [
        ("PerProcessUserTimeLimit", ctypes.c_int64),
        ("PerJobUserTimeLimit", ctypes.c_int64),
        ("LimitFlags", wintypes.DWORD),
        ("MinimumWorkingSetSize", ctypes.c_size_t),
        ("MaximumWorkingSetSize", ctypes.c_size_t),
        ("ActiveProcessLimit", wintypes.DWORD),
        ("Affinity", ctypes.c_size_t),
        ("PriorityClass", wintypes.DWORD),
        ("SchedulingClass", wintypes.DWORD),
    ]


class ExtendedLimits(ctypes.Structure):
    _fields_ = [
        ("BasicLimitInformation", BasicLimits),
        ("IoInfo", IoCounters),
        ("ProcessMemoryLimit", ctypes.c_size_t),
        ("JobMemoryLimit", ctypes.c_size_t),
        ("PeakProcessMemoryUsed", ctypes.c_size_t),
        ("PeakJobMemoryUsed", ctypes.c_size_t),
    ]


def process_tree(pid):
    parents = {}
    snapshot = kernel32.CreateToolhelp32Snapshot(SNAPSHOT_PROCESSES, 0)
    entry = ProcessEntry()
    entry.dwSize = ctypes.sizeof(ProcessEntry)
    more = kernel32.Process32FirstW(snapshot, ctypes.byref(entry))
    while more:
        parents[entry.th32ProcessID] = entry.th32ParentProcessID
        more = kernel32.Process32NextW(snapshot, ctypes.byref(entry))
    kernel32.CloseHandle(snapshot)
    tree = {pid}
    grew = True
    while grew:
        grew = False
        for child, parent in parents.items():
            if parent in tree and child not in tree:
                tree.add(child)
                grew = True
    return tree


def windows_of(pid):
    found = []
    tree = process_tree(pid)

    def collect(hwnd, _):
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        if owner.value in tree and user32.IsWindowVisible(hwnd):
            found.append(hwnd)
        return True

    user32.EnumWindows(ENUM_PROC(collect), 0)
    return found


def keep_behind(process, previous, report, locked):
    deadline = time.monotonic() + WATCH_SECONDS
    seen = set()
    stolen = 0
    while time.monotonic() < deadline and process.poll() is None:
        foreground = user32.GetForegroundWindow()
        for hwnd in windows_of(process.pid):
            if hwnd == foreground:
                stolen += 1
                if previous:
                    user32.SetForegroundWindow(previous)
                user32.SetWindowPos(hwnd, HWND_BOTTOM, 0, 0, 0, 0, SWP_FLAGS)
            elif hwnd not in seen:
                user32.SetWindowPos(hwnd, HWND_BOTTOM, 0, 0, 0, 0, SWP_FLAGS)
            seen.add(hwnd)
        time.sleep(POLL_SECONDS)
    if locked:
        user32.LockSetForegroundWindow(UNLOCK_FOREGROUND)
    if report:
        print("godot_background: %d window(s), took the foreground %d time(s), foreground lock %s" % (len(seen), stolen, "on" if locked else "refused"), file=sys.stderr, flush=True)


def kill_with_launcher(process):
    job = kernel32.CreateJobObjectW(None, None)
    if not job:
        return None
    limits = ExtendedLimits()
    limits.BasicLimitInformation.LimitFlags = KILL_ON_JOB_CLOSE
    kernel32.SetInformationJobObject(job, EXTENDED_LIMIT_INFORMATION, ctypes.byref(limits), ctypes.sizeof(limits))
    kernel32.AssignProcessToJobObject(job, wintypes.HANDLE(int(process._handle)))
    return job


def main():
    arguments = sys.argv[1:]
    report = "--report-focus" in arguments
    arguments = [entry for entry in arguments if entry != "--report-focus"]
    previous = user32.GetForegroundWindow()
    locked = bool(user32.LockSetForegroundWindow(LOCK_FOREGROUND))
    startup = subprocess.STARTUPINFO()
    startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = SW_SHOWNOACTIVATE
    process = subprocess.Popen([GODOT] + arguments, startupinfo=startup, creationflags=CREATE_NO_WINDOW, stdin=subprocess.DEVNULL, stdout=sys.stdout, stderr=sys.stderr)
    job = kill_with_launcher(process)
    watcher = threading.Thread(target=keep_behind, args=(process, previous, report, locked), daemon=True)
    watcher.start()
    try:
        code = process.wait()
    except KeyboardInterrupt:
        process.kill()
        code = 1
    watcher.join(timeout=1.0)
    if locked:
        user32.LockSetForegroundWindow(UNLOCK_FOREGROUND)
    if job:
        kernel32.CloseHandle(job)
    sys.exit(code)


if __name__ == "__main__":
    main()
