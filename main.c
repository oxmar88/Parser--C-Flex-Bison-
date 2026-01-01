#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include "inter.h"
#include "syntax.tab.h"

extern int yyparse(void);
extern void yyrestart(FILE *);

extern unsigned lexError;
extern unsigned synError;
pInterCodeList interCodeList;

int has_cmm_extension(const char *filename) {
    const char *dot = strrchr(filename, '.');
    return dot && strcmp(dot, ".cmm") == 0;
}

void build_output_path(char *outpath, const char *filename) {
    const char *base = strrchr(filename, '/');
    base = base ? base + 1 : filename;
    snprintf(outpath, 512, "my-output/%s", base);
}

int main(void)
{
    const char *input_dir = "test/in";
    const char *output_dir = "my-output";
    struct dirent *entry;
    DIR *dir = opendir(input_dir);
    if (!dir) return 1;

    /* create output directory if not exists */
    struct stat st = {0};
    if (stat(output_dir, &st) == -1) mkdir(output_dir, 0755);

    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_type == DT_REG && has_cmm_extension(entry->d_name)) {
            char inpath[512], outpath[512];
            snprintf(inpath, sizeof(inpath), "%s/%s", input_dir, entry->d_name);
            build_output_path(outpath, entry->d_name);

            FILE *fr = fopen(inpath, "r");
            FILE *fw = fopen(outpath, "w");

            lexError = synError = 0;
            interCodeList = newInterCodeList();
            yyrestart(fr);
            yyparse();
            printInterCode(fw, interCodeList);

            fclose(fr);
            fclose(fw);
        }
    }

    closedir(dir);
    return 0;
}
