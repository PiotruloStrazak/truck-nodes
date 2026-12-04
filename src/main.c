#include <curses.h>

int main()
{
    initscr();
    raw();
    printw("hello world!\n");
    refresh();
    getch();
    endwin();
    return 0;
}