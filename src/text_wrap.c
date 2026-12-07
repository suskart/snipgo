/* 文字自动折行排版：按截图选区右边界算可用宽度。
 * text_box（测量）、text_draw（绘制）、text_index_at（光标）、text_sel_paint（选中高亮）
 * 共用这里的行数据，保证四处完全一致。 */
#include "common.h"
#include "ov_layout.inc"

HFONT get_font(int px, int bold); /* ov_base.S */

extern uint8_t O[]; /* ov_base.S: 截图覆盖层的状态 */

int tw_lh;   /* 行高（像素） */
int tw_n;    /* 行数 */
int *tw_start; /* 每行首字符 */
int *tw_end;   /* 每行尾字符（不含） */
int *tw_w;     /* 每行宽度 */

static int *tw_buf; /* 三组行数据共用一块内存 */
static int tw_cap;

static bool is_low_surrogate(int c) { return c >= 0xDC00 && c <= 0xDFFF; }
static bool is_high_surrogate(int c) { return c >= 0xD800 && c <= 0xDBFF; }

/* 保证行数据容量够 lines 行 */
static bool tw_room(int lines)
{
    if (lines <= tw_cap)
        return true;
    int cap = tw_cap ? tw_cap : 256;
    while (cap < lines)
        cap *= 2;
    int *p = mem_grow(tw_buf, (size_t)cap * 3 * sizeof(int));
    if (!p)
        return false;
    tw_buf = p;
    tw_cap = cap;
    tw_start = p;
    tw_end = p + cap;
    tw_w = p + cap * 2;
    return true;
}

/* 折行排版 t[0..n)，x 为文字左边界：选区右边界到 x 的宽度内贪心折行，
 * 遇到换行符换行；英文尽量在空格后断开，中文按字断开。返回行数。 */
int text_wrap(const WCHAR *t, int n, int px, int x)
{
    HDC dc = *(HDC *)(O + OV_MDC);
    HFONT f = get_font(px, 1); /* 与 text_draw 一致：文字加粗 */
    HGDIOBJ old = f ? SelectObject(dc, f) : 0;
    TEXTMETRICW tm;

    if (n < 0)
        n = 0;
    if (!GetTextMetricsW(dc, &tm) || tm.tmHeight <= 0)
        tm.tmHeight = px > 0 ? px : 1;
    tw_lh = tm.tmHeight;
    if (!tw_room(n + 2)) { /* 内存不足：退化成一行 */
        tw_n = 0;
        if (f)
            SelectObject(dc, old);
        return 0;
    }

    RECT *sel = (RECT *)(O + OV_SEL);
    int wrapw = (int)sel->right - x; /* 选区右边界：截图的框 */
    if (sel->right <= sel->left)
        wrapw = 32000; /* 没有选区：不折行 */
    else if (wrapw < 8)
        wrapw = 8;
    if (wrapw > 32000)
        wrapw = 32000;

    int count = 0, s = 0;
    for (;;) {
        int seg = s;
        while (seg < n && t[seg] != 10)
            seg++;
        int e;
        if (seg == s) {
            e = s; /* 空行：连续换行或末尾换行 */
        } else {
            INT fit = 0;
            SIZE sz;
            GetTextExtentExPointW(dc, t + s, seg - s, wrapw, &fit, NULL, &sz);
            if (fit >= seg - s) {
                e = seg; /* 本段放得下 */
            } else {
                if (fit < 1)
                    fit = 1;
                e = s + fit;
                if (e < seg && is_low_surrogate(t[e]))
                    e--; /* 不拆代理对 */
                if (e > s && e < seg && t[e] != 32 && t[e - 1] != 32) {
                    int k = e - 1; /* 英文退到最近的空格后 */
                    while (k > s && t[k] != 32)
                        k--;
                    if (k > s && t[k] == 32)
                        e = k + 1;
                }
                if (e <= s) {
                    e = s + 1;
                    if (is_high_surrogate(t[s]) && e < seg && is_low_surrogate(t[e]))
                        e++;
                }
            }
        }
        tw_start[count] = s;
        tw_end[count] = e;
        if (e > s) {
            SIZE lsz;
            GetTextExtentPoint32W(dc, t + s, e - s, &lsz);
            tw_w[count] = lsz.cx;
        } else {
            tw_w[count] = 0;
        }
        count++;
        if (e >= n || count > TEXT_MAX + 1)
            break;
        s = t[e] == 10 ? e + 1 : e;
    }

    if (f)
        SelectObject(dc, old);
    tw_n = count;
    return count;
}
