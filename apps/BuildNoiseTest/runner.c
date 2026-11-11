// A bounded process supervisor. Only its own process group is ever signalled.
#include <unistd.h>
#include <signal.h>
#include <sys/wait.h>
#include <sys/time.h>
#include <sys/resource.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <math.h>

static volatile sig_atomic_t stopping;
static void stop(int sig) { stopping = sig; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec+t.tv_nsec/1e9; }
int main(int argc,char **argv) {
    if(argc!=7) return 64;
    char *end=0;
    long duration=strtol(argv[3],&end,10);
    if(!*argv[3] || *end || duration<1 || duration>2147483647L) return 64;
    int count=atoi(argv[2]), seconds=(int)duration, parent=atoi(argv[5]);
    if(count<1 || count>12 || parent<2) return 64;
    if(strcmp(argv[1],"compile") && strcmp(argv[1],"pulse") && strcmp(argv[1],"cpu")) return 64;
    if(setpgid(0,0)!=0 || getpgrp()!=getpid()) return 70;
    signal(SIGTERM,stop); signal(SIGINT,stop); signal(SIGHUP,stop); signal(SIGPIPE,SIG_IGN);
    pid_t children[12]={0}; double start=now(), last=0; int failures=0, complete=0;
    int pulsed=!strcmp(argv[1],"pulse"), cpu=!strcmp(argv[1],"cpu");
    while(!stopping && now()-start<seconds && getppid()==parent && kill(parent,0)==0) {
        double elapsed=now()-start;
        int active=!pulsed || ((int)elapsed%16)<10;
        for(int i=0;i<count;i++) {
            if(children[i]) {
                int status; pid_t done=waitpid(children[i],&status,WNOHANG);
                if(done==children[i]) {
                    if(WIFEXITED(status) && WEXITSTATUS(status)==0) complete++;
                    else if(active) failures++;
                    children[i]=0;
                }
            }
            if(!active) { if(children[i]) kill(children[i],SIGTERM); continue; }
            if(children[i]) continue;
            pid_t p=fork();
            if(p==0) {
                signal(SIGTERM,SIG_DFL); signal(SIGINT,SIG_DFL); signal(SIGHUP,SIG_DFL);
                // Bounded workers, no intentional swapping or disk output.
                if(cpu) {
                    volatile double value=0.2;
                    for(;;) for(int j=0;j<100000;j++) value=sin(value)+cos(value*0.7);
                }
                struct rlimit r={1024ULL*1024*1024,1024ULL*1024*1024};
                setrlimit(RLIMIT_DATA,&r);
                execl(argv[6],argv[6],"-x","c++","-std=c++17","-O2","-c",argv[4],"-o","/dev/null",(char *)0);
                _exit(127);
            }
            if(p<0) { stopping=1; break; }
            children[i]=p;
        }
        if(failures>count*2) { fprintf(stderr,"编译器连续失败，测试已停止。\n"); stopping=1; }
        if(elapsed-last>=1) { printf("elapsed=%.0f active=%d completed=%d\n",elapsed,active,complete); fflush(stdout); last=elapsed; }
        usleep(100000);
    }
    // Ignore TERM in the supervisor while its complete child group exits.
    signal(SIGTERM,SIG_IGN); kill(-getpgrp(),SIGTERM);
    for(int n=0;n<20;n++) { while(waitpid(-1,0,WNOHANG)>0){} usleep(50000); }
    for(int i=0;i<count;i++) if(children[i]>0) kill(children[i],SIGKILL);
    while(waitpid(-1,0,0)>0){}
    return failures>count*2 ? 1 : 0;
}
