# read radio counters without restarting the router: pause it, talk to the radio, resume it
import os,termios,time,subprocess,select,signal
pid=int(subprocess.check_output(["systemctl","show","-p","MainPID","--value","mavlink-router"]).strip())
os.kill(pid,signal.SIGSTOP)
fd=os.open("/dev/sik",os.O_RDWR|os.O_NOCTTY)
orig=termios.tcgetattr(fd)
def rd(t):
    out=b"";end=time.time()+t
    while time.time()<end:
        if select.select([fd],[],[],0.1)[0]: out+=os.read(fd,65536)
    return out
try:
    a=termios.tcgetattr(fd);a[6][termios.VMIN]=0;a[6][termios.VTIME]=0;termios.tcsetattr(fd,termios.TCSANOW,a)
    time.sleep(1.2);termios.tcflush(fd,termios.TCIFLUSH)
    os.write(fd,b"+++");r=rd(1.4)
    os.write(fd,b"ATI7\r\n");print("ground:",rd(1.0).decode(errors="replace").strip().splitlines()[-1])
    os.write(fd,b"RTI7\r\n");print("boat:  ",rd(1.8).decode(errors="replace").strip().splitlines()[-1])
finally:
    os.write(fd,b"\r\nATO\r\n");time.sleep(0.3)
    termios.tcsetattr(fd,termios.TCSANOW,orig);os.close(fd)
    os.kill(pid,signal.SIGCONT)
