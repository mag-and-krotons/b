/* cb.h: the C library cb gives the programs it builds, all of it declared here; every standard header is this one.
 * Linux x86-64 layouts. Written for what the BeTeR kernel uses, and no more. */
#ifndef CB_H
#define CB_H
typedef signed char int8_t;            typedef unsigned char uint8_t;
typedef short int16_t;                 typedef unsigned short uint16_t;
typedef int int32_t;                   typedef unsigned int uint32_t;
typedef long int64_t;                  typedef unsigned long uint64_t;
typedef unsigned long size_t;          typedef long ssize_t;          typedef long ptrdiff_t;
typedef unsigned long uintptr_t;       typedef long intptr_t;
typedef long off_t;                    typedef long time_t;           typedef unsigned int socklen_t;
typedef unsigned int mode_t;
#define NULL ((void *)0)
#define EOF (-1)
#define SEEK_SET 0
#define SEEK_END 2
#define EXIT_FAILURE 1
#define EXIT_SUCCESS 0
#define EEXIST 17
#define EINPROGRESS 115
extern int errno;

typedef struct cb_file FILE;
extern FILE *stdin, *stdout, *stderr;
FILE  *fopen(const char *path, const char *mode);
int    fclose(FILE *f);
size_t fread(void *p, size_t size, size_t n, FILE *f);
size_t fwrite(const void *p, size_t size, size_t n, FILE *f);
int    fseek(FILE *f, long off, int whence);
long   ftell(FILE *f);
int    fflush(FILE *f);
int    fgetc(FILE *f);
int    fputc(int c, FILE *f);
int    putchar(int c);
char  *fgets(char *s, int n, FILE *f);
int    printf(const char *fmt, ...);
int    fprintf(FILE *f, const char *fmt, ...);
int    sprintf(char *s, const char *fmt, ...);
int    snprintf(char *s, size_t n, const char *fmt, ...);
int    sscanf(const char *s, const char *fmt, ...);
int    fscanf(FILE *f, const char *fmt, ...);
void   perror(const char *s);
int    remove(const char *path);

void  *malloc(size_t n);
void  *calloc(size_t n, size_t size);
void  *realloc(void *p, size_t n);
void   free(void *p);
void   exit(int status);
int    atoi(const char *s);
long long atoll(const char *s);
unsigned long long strtoull(const char *s, char **end, int base);
char  *getenv(const char *name);
void   qsort(void *base, size_t n, size_t size, int (*cmp)(const void *, const void *));
int    system(const char *cmd);

void  *memcpy(void *d, const void *s, size_t n);
void  *memset(void *d, int c, size_t n);
int    memcmp(const void *a, const void *b, size_t n);
size_t strlen(const char *s);
int    strcmp(const char *a, const char *b);
int    strncmp(const char *a, const char *b, size_t n);
char  *strcpy(char *d, const char *s);
char  *strncpy(char *d, const char *s, size_t n);
char  *strchr(const char *s, int c);
char  *strrchr(const char *s, int c);
char  *strstr(const char *h, const char *n);
char  *strdup(const char *s);
char  *strtok(char *s, const char *delim);
int    isspace(int c);

double log2(double x);

#define O_RDONLY 0
#define O_NONBLOCK 04000
#define F_GETFL 3
#define F_SETFL 4
int    open(const char *path, int flags, ...);
int    fcntl(int fd, int cmd, ...);
int    close(int fd);
ssize_t read(int fd, void *p, size_t n);
ssize_t write(int fd, const void *p, size_t n);
int    chmod(const char *path, mode_t mode);

#define PROT_READ 1
#define MAP_PRIVATE 2
#define MAP_FAILED ((void *)-1)
void  *mmap(void *addr, size_t n, int prot, int flags, int fd, off_t off);
int    munmap(void *addr, size_t n);

struct stat { unsigned long st_dev, st_ino, st_nlink; unsigned int st_mode, st_uid, st_gid, cb_pad0; unsigned long st_rdev;
              long st_size, st_blksize, st_blocks; long cb_times[6]; long cb_unused[3]; };
#define S_ISDIR(m) (((m) & 0170000) == 0040000)
#define S_ISREG(m) (((m) & 0170000) == 0100000)
int    stat(const char *path, struct stat *st);
int    fstat(int fd, struct stat *st);
int    mkdir(const char *path, mode_t mode);

struct dirent { unsigned long d_ino; long d_off; unsigned short d_reclen; unsigned char d_type; char d_name[256]; };
typedef struct cb_dir DIR;
DIR   *opendir(const char *path);
struct dirent *readdir(DIR *d);
int    closedir(DIR *d);

struct timespec { long tv_sec; long tv_nsec; };
struct timeval { long tv_sec; long tv_usec; };
#define CLOCK_MONOTONIC 1
int    clock_gettime(int clock, struct timespec *ts);
time_t time(time_t *t);
int    nanosleep(const struct timespec *req, struct timespec *rem);

#define AF_UNSPEC 0
#define AF_INET 2
#define AF_INET6 10
#define SOCK_STREAM 1
#define SOCK_DGRAM 2
#define SOL_SOCKET 1
#define SO_REUSEADDR 2
#define SO_ERROR 4
#define SO_RCVTIMEO 20
#define SO_SNDTIMEO 21
#define IPPROTO_IPV6 41
#define IPV6_V6ONLY 26
#define AI_PASSIVE 1
#define INADDR_LOOPBACK 0x7f000001
struct sockaddr { unsigned short sa_family; char sa_data[14]; };
struct in_addr { uint32_t s_addr; };
struct sockaddr_in { unsigned short sin_family; unsigned short sin_port; struct in_addr sin_addr; char sin_zero[8]; };
struct sockaddr_storage { unsigned short ss_family; char cb_data[126]; };
struct addrinfo { int ai_flags, ai_family, ai_socktype, ai_protocol; socklen_t ai_addrlen; struct sockaddr *ai_addr;
                  char *ai_canonname; struct addrinfo *ai_next; };
int    socket(int domain, int type, int protocol);
int    connect(int fd, const struct sockaddr *a, socklen_t n);
int    bind(int fd, const struct sockaddr *a, socklen_t n);
int    listen(int fd, int backlog);
int    accept(int fd, struct sockaddr *a, socklen_t *n);
int    setsockopt(int fd, int level, int name, const void *v, socklen_t n);
int    getsockopt(int fd, int level, int name, void *v, socklen_t *n);
int    getsockname(int fd, struct sockaddr *a, socklen_t *n);
int    getaddrinfo(const char *host, const char *port, const struct addrinfo *hints, struct addrinfo **res);
void   freeaddrinfo(struct addrinfo *res);
uint16_t htons(uint16_t v);
uint32_t htonl(uint32_t v);
int    inet_pton(int af, const char *s, void *dst);
const char *inet_ntop(int af, const void *src, char *dst, socklen_t n);
typedef struct { unsigned long fds_bits[16]; } fd_set;
#define FD_ZERO(s) memset((s), 0, sizeof(fd_set))
#define FD_SET(fd, s) ((s)->fds_bits[(fd) / 64] |= 1UL << ((fd) % 64))
int    select(int n, fd_set *r, fd_set *w, fd_set *e, struct timeval *t);
#endif
