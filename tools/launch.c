// Local macOS launcher. The installed engine loads this working copy directly.
#include <mach-o/dyld.h>
#include <libgen.h>
#include <limits.h>
#include <stdlib.h>
#include <unistd.h>
#include <stdio.h>
int main(int argc,char **argv) {
    char path[PATH_MAX],absolute[PATH_MAX];
    uint32_t length=sizeof(path);
    if(_NSGetExecutablePath(path,&length)!=0 || !realpath(path,absolute)) return 1;
    char *root=absolute;
    for(int i=0;i<5;i++) root=dirname(root);
    if(chdir(root) || access("project.godot",R_OK))return 2;
    const char *godot="/Applications/Godot.app/Contents/MacOS/Godot";
    if(getenv("MOO_VERIFY"))execl(godot,godot,"--path",".","--quit-after","12",NULL);
    else execl(godot,godot,"--path",".",NULL);
    perror("Godot");
    return 3;
}
