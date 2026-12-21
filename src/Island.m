// 时岛 · A single AppKit panel, with no network services or third-party code.
#import <Cocoa/Cocoa.h>
#import <math.h>
#ifdef VERIFY
#import <mach/mach.h>
#endif
#ifdef MEASURE
#import <sys/time.h>
#endif
#define R NSMakeRect
#define P NSMakePoint
#define F(...) [NSString stringWithFormat:__VA_ARGS__]
#define D [NSUserDefaults standardUserDefaults]
#define getN(k) [D doubleForKey:@ #k]
#define put(k, v) [D setDouble:(v) forKey:@ #k]
#import <mach/mach_time.h>
#import <time.h>
// Calendar time follows macOS. Interval measurements use a separate clock
// that advances during sleep and cannot jump when the user adjusts the date.
static inline double wallNow(void) {
    struct timespec ts;
    clock_gettime(CLOCK_REALTIME, &ts);
    return (double)ts.tv_sec + ts.tv_nsec * 1e-9;
}
#define NOW wallNow()
static inline double steadyNow(void) {
    static mach_timebase_info_data_t base;
    if (!base.denom)
        mach_timebase_info(&base);
    return (double)mach_continuous_time() * base.numer / base.denom * 1e-9;
}
static double countdownEnd, watchStart, snoozeEnd;
static void restoreIntervals(void) {
    double delta = steadyNow() - NOW;
    if (getN(end))
        countdownEnd = getN(end) + delta;
    if (getN(since))
        watchStart = getN(since) + delta;
    if (getN(snooze))
        snoozeEnd = getN(snooze) + delta;
}
static void saveIntervals(void) {
    double delta = NOW - steadyNow();
    if (getN(end))
        put(end, countdownEnd + delta);
    if (getN(since))
        put(since, watchStart + delta);
    if (getN(snooze))
        put(snooze, snoozeEnd + delta);
}
#define W 360
#define H 298
enum { Down, Watch, Alarm, Prefs };
enum {
    Expand = 1,
    Settings,
    Close,
    More,
    Audio,
    Start,
    Clear,
    Snooze,
    Hush,
    Daily,
    Seconds,
    Ink,
    Paper,
    ResetColors,
    Sound,
    Test,
    Screen,
    Quit,
    AlarmOn,
    Tab = 30,
    Preset = 40,
    Digit = 50,
    Plus = 60,
    Minus = 70,
    Theme = 80,
    Tone = 90,
    Motif = 100,
    Display = 110
};
static int preset[] = {1, 5, 15, 25, 45};
static int palette[][2] = {{0x101215, 0xf5f7fa},
                           {0x102d2a, 0xaaf4d7},
                           {0x262039, 0xe2d6ff},
                           {0xf9ecd6, 0x532e20},
                           {0xf3f6fa, 0x1b3455}};
static NSArray *tones, *motifs;
static NSColor *bg, *fg, *muted, *tile, *accent, *onAccent, *subtle;
static NSColor *rgb(int v) {
    return [NSColor colorWithSRGBRed:((v >> 16) & 255) / 255.
                               green:((v >> 8) & 255) / 255.
                                blue:(v & 255) / 255.
                               alpha:1];
}
static int hex(NSColor *c) {
    c = [c colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
    return (int)round(c.redComponent * 255) * 65536 + (int)round(c.greenComponent * 255) * 256 +
           (int)round(c.blueComponent * 255);
}
static CGFloat light(NSColor *c) {
    return c.redComponent * .27 + c.greenComponent * .64 + c.blueComponent * .09;
}
static NSColor *mix(NSColor *c, CGFloat t, NSColor *b) {
    return [c blendedColorWithFraction:t ofColor:b];
}
static void colors(void) {
    bg = rgb(getN(back));
    fg = rgb(getN(text));
    BOOL dark = light(bg) < .56;
    NSColor *contrast = dark ? NSColor.whiteColor : NSColor.blackColor;
    accent = rgb(dark ? 0x79edc4 : 0x086652);
    onAccent = rgb(dark ? 0x072c24 : 0xf6fffa);
    muted = mix(bg, .65, contrast);
    tile = mix(bg, dark ? .077 : .066, contrast);
    subtle = mix(bg, .15, contrast);
}
static NSBezierPath *path(NSRect r, CGFloat radius) {
    return [NSBezierPath bezierPathWithRoundedRect:r xRadius:radius yRadius:radius];
}
static void box(NSRect r, CGFloat radius, NSColor *c) {
    [c setFill];
    [path(r, radius) fill];
}
static void rim(NSRect r, CGFloat radius, CGFloat width, NSColor *c) {
    NSBezierPath *b = path(r, radius);
    b.lineWidth = width;
    [c setStroke];
    [b stroke];
}
static void line(CGFloat x, CGFloat y, CGFloat u, CGFloat v, CGFloat width, NSColor *c) {
    NSBezierPath *p = [NSBezierPath bezierPath];
    [p moveToPoint:P(x, y)];
    [p lineToPoint:P(u, v)];
    p.lineWidth = width;
    p.lineCapStyle = NSLineCapStyleRound;
    [c setStroke];
    [p stroke];
}
static void label(NSString *s, CGFloat x, CGFloat y, CGFloat size, NSColor *c, CGFloat weight, BOOL mono,
                  BOOL center) {
    NSFont *font = mono ? [NSFont monospacedDigitSystemFontOfSize:size weight:weight]
                        : [NSFont systemFontOfSize:size weight:weight];
    NSDictionary *a = @{NSFontAttributeName : font, NSForegroundColorAttributeName : c};
    NSSize z = [s sizeWithAttributes:a];
    [s drawAtPoint:P(round((x - (center ? z.width / 2 : 0)) * 2) / 2, round((y - z.height / 2) * 2) / 2)
        withAttributes:a];
}
static void txt(NSString *s, CGFloat x, CGFloat y, CGFloat size, NSColor *c) {
    label(s, x, y, size, c, NSFontWeightMedium, NO, YES);
}
static void number(NSString *s, CGFloat x, CGFloat y, CGFloat size, NSColor *c) {
    label(s, x, y, size, c, NSFontWeightSemibold, YES, YES);
}
static void icon(NSString *name, CGFloat x, CGFloat y, CGFloat size, NSColor *c) {
    NSImage *img = [NSImage imageWithSystemSymbolName:name accessibilityDescription:nil];
    NSImageSymbolConfiguration *conf =
        [NSImageSymbolConfiguration configurationWithPointSize:size weight:NSFontWeightMedium];
    conf = [conf configurationByApplyingConfiguration:[NSImageSymbolConfiguration
                                                          configurationWithPaletteColors:@[ c ]]];
    img = [img imageWithSymbolConfiguration:conf];
    NSSize z = img.size;
    [img drawInRect:R(round(x - z.width / 2), round(y - z.height / 2), z.width, z.height)
              fromRect:NSZeroRect
             operation:NSCompositingOperationSourceOver
              fraction:1
        respectFlipped:YES
                 hints:nil];
}
// In a flipped view zero points up and positive angles rotate clockwise.
static NSPoint handVector(double turns, CGFloat length) {
    return P(length * sin(turns * 2 * M_PI), -length * cos(turns * 2 * M_PI));
}
static void handDirections(NSDateComponents *d, CGFloat radius, NSPoint *hour, NSPoint *minute) {
    double m = d.minute + d.second / 60.;
    *minute = handVector(m / 60., radius * .58);
    *hour = handVector((d.hour % 12 + m / 60.) / 12., radius * hypot(.45, .22));
}
static void dial(CGFloat x, CGFloat y, CGFloat r, CGFloat fraction, NSDateComponents *d) {
    BOOL timer = d == nil;
    rim(R(x - r, y - r, 2 * r, 2 * r), r, 1.7, timer ? subtle : accent);
    if (timer) {
        NSBezierPath *p = [NSBezierPath bezierPath];
        [p appendBezierPathWithArcWithCenter:P(x, y)
                                      radius:r
                                  startAngle:-90
                                    endAngle:-90 + 360 * fraction
                                   clockwise:NO];
        p.lineCapStyle = NSLineCapStyleRound;
        p.lineWidth = 1.9;
        [accent setStroke];
        [p stroke];
    } else {
        NSPoint hour, minute;
        handDirections(d, r, &hour, &minute);
        line(x, y, x + minute.x, y + minute.y, 1.65, accent);
        line(x, y, x + hour.x, y + hour.y, 1.65, accent);
    }
}
static NSString *duration(int n, BOOL full) {
    return n >= 3600 || full ? F(@"%02d:%02d:%02d", n / 3600, n / 60 % 60, n % 60)
                             : F(@"%02d:%02d", n / 60, n % 60);
}
static NSDateComponents *parts(NSDate *date) {
    return [NSCalendar.currentCalendar
        components:NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitWeekday | NSCalendarUnitHour |
                   NSCalendarUnitMinute | NSCalendarUnitSecond
          fromDate:date];
}
static NSString *clockStr(NSDateComponents *d, BOOL sec) {
    return sec ? F(@"%02ld:%02ld:%02ld", d.hour, d.minute, d.second) : F(@"%02ld:%02ld", d.hour, d.minute);
}
static double nextAlarm(double now, int h, int m) {
    NSDate *n = [NSCalendar.currentCalendar nextDateAfterDate:[NSDate dateWithTimeIntervalSince1970:now]
                                                 matchingHour:h
                                                       minute:m
                                                       second:0
                                                      options:NSCalendarMatchNextTime];
    return n.timeIntervalSince1970;
}
static BOOL running(void) {
    return getN(end) > 0;
}
static BOOL timerSet(void) {
    return running() || getN(left) > 0;
}
static double leftAt(double t) {
    return MAX(0., running() ? countdownEnd - t : getN(left));
}
static double elapsed(double t) {
    return MAX(0., getN(total) + (getN(since) ? t - watchStart : 0));
}
static int ringing(void) {
    return (int)getN(ring);
}
static int currentPage(void) {
    return (int)getN(page);
}
static BOOL alarmSet(void) {
    return getN(alarm) > 0;
}
static void setAlarm(double now) {
    put(alarm, nextAlarm(now, getN(ah), getN(am)));
}
static int checkTime(double now) {
    int fired = 0;
    double steady = steadyNow();
    if (running() && steady >= countdownEnd) {
        put(end, 0);
        put(left, 0);
        fired |= 1;
    }
    if (alarmSet() && now >= getN(alarm)) {
        if (getN(daily))
            setAlarm(now);
        else
            put(alarm, 0);
        fired |= 2;
    }
    if (getN(snooze) && steady >= snoozeEnd) {
        put(snooze, 0);
        fired |= 4;
    }
    if (fired)
        put(ring, ringing() | fired);
    return fired;
}
@interface IslandPanel : NSPanel
@property BOOL wantsInput;
@end
@implementation IslandPanel
- (BOOL)canBecomeKeyWindow {
    return self.wantsInput;
}
- (BOOL)canBecomeMainWindow {
    return NO;
}
@end

@interface Island : NSView <NSApplicationDelegate, NSMenuDelegate> {
    IslandPanel *panel;
    dispatch_source_t pulse;
    NSSound *audio;
    id outside;
    BOOL opened, hover, preferences, inMenu, picking, editingText;
    NSInteger hot, pressed, focus, firstDigit;
    double firstAt, ringAt, scrollSum;
    NSMenu *currentMenu;
    NSRect zones[48];
    int actions[48], count;

    NSTrackingArea *tracking;
}
@end
@implementation Island
- (BOOL)isFlipped {
    return YES;
}
- (BOOL)acceptsFirstResponder {
    return YES;
}
- (BOOL)acceptsFirstMouse:(NSEvent *)e {
    return YES;
}
- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (tracking)
        [self removeTrackingArea:tracking];
    tracking =
        [[NSTrackingArea alloc] initWithRect:NSZeroRect
                                     options:NSTrackingActiveAlways | NSTrackingMouseEnteredAndExited |
                                             NSTrackingMouseMoved | NSTrackingInVisibleRect
                                       owner:self
                                    userInfo:nil];
    [self addTrackingArea:tracking];
}
- (void)zone:(NSRect)r code:(int)a {
    if (count >= 48)
        return;
    zones[count] = r;
    actions[count++] = a;
}
- (int)hit:(NSPoint)p {
    for (int i = count - 1; i >= 0; i--)
        if (NSPointInRect(p, zones[i]))
            return actions[i];
    return 0;
}
- (void)button:(int)a rect:(NSRect)r text:(NSString *)s sym:(NSString *)sym style:(int)style {
    [self zone:r code:a];
    NSColor *base = style == 2 ? accent : (style == 1 ? tile : (style == 3 ? mix(bg, .14, accent) : bg));
    NSColor *color = style == 2 ? onAccent : (style == 3 ? accent : fg);
    if (hot == a)
        base = mix(base, pressed == a ? .22 : .095, color);
    if (style || hot == a)
        box(r, MIN(14, r.size.height / 2), base);
    CGFloat x = NSMidX(r), y = NSMidY(r);
    if (sym && s) {
        CGFloat offset =
            [s sizeWithAttributes:@{NSFontAttributeName : [NSFont systemFontOfSize:14]}].width / 2 + 5;
        icon(sym, x - offset, y, 13, color);
        txt(s, x + 10, y, 14, color);
    } else if (sym)
        icon(sym, x, y, 15, color);
    else
        txt(s, x, y, style == 2 ? 15 : 13, color);
}
- (void)header:(NSDateComponents *)d {
    if (preferences) {
        [self button:Settings rect:R(13, 11, 34, 34) text:nil sym:@"chevron.left" style:1];
        label(@"外观与提醒", 58, 28, 16, fg, NSFontWeightSemibold, NO, NO);
        [self button:More rect:R(W - 91, 11, 34, 34) text:nil sym:@"ellipsis" style:0];
    } else {
        dial(30, 29, 9, 0, d);
        number(clockStr(d, YES), 92, 29, 18, fg);
        NSString *date =
            F(@"%ld月%ld日 周%@", d.month, d.day,
              [@[ @"日", @"一", @"二", @"三", @"四", @"五", @"六" ] objectAtIndex:d.weekday - 1]);
        label(date, 147, 29, 12, muted, NSFontWeightMedium, NO, NO);
        [self button:Settings rect:R(W - 91, 11, 34, 34) text:nil sym:@"gearshape" style:0];
    }
    [self button:Close rect:R(W - 51, 11, 34, 34) text:nil sym:@"chevron.up" style:0];
}
- (void)tabs {
    box(R(18, 56, 324, 38), 14, tile);
    for (int i = 0; i < 3; i++) {
        int x = 22 + 106 * i;
        BOOL sel = currentPage() == i;
        NSRect r = R(x, 60, 104, 30);
        [self zone:r code:Tab + i];
        if (sel || hot == Tab + i)
            box(r, 11, sel ? subtle : mix(tile, .05, fg));
        NSColor *c = sel ? fg : muted;
        icon(@[ @"timer", @"stopwatch", @"alarm" ][i], x + (i ? 32 : 25), 75, 13, sel ? accent : c);
        txt(@[ @"倒计时", @"秒表", @"闹钟" ][i], x + 62, 75, 13, c);
        if (i == Alarm && (alarmSet() || getN(snooze)))
            box(R(x + 86, 67, 5, 5), 2.5, accent);
        if (i != Alarm && (i == Watch ? getN(since) > 0 : timerSet()))
            box(R(x + 91, 67, 5, 5), 2.5, accent);
    }
}
- (int)value:(int)i {
    if (currentPage() == Alarm)
        return i ? getN(am) : getN(ah);
    int n = getN(length);
    return i == 0 ? n / 3600 : i == 1 ? n / 60 % 60 : n % 60;
}
- (void)digits:(BOOL)alarm {
    int n = alarm ? 2 : 3;
    for (int i = 0; i < n; i++) {
        int x = alarm ? 46 + i * 142 : 18 + i * 112, w = alarm ? 126 : 100;
        NSRect r = R(x, 113, w, 64);
        BOOL edit = focus == i;
        box(r, 15, edit ? mix(bg, .10, accent) : tile);
        if (edit || hot == Digit + i)
            rim(NSInsetRect(r, .6, .6), 15, 1.2, edit ? accent : muted);
        if (i)
            txt(@":", x - (alarm ? 8 : 6), 143, 19, muted);
        number(F(@"%02d", [self value:i]), x + (alarm ? 39 : 30), 144, alarm ? 35 : 32, edit ? accent : fg);
        txt(@[ @"时", @"分", @"秒" ][i], x + w - 39, 149, 12, muted);
        [self zone:r code:Digit + i];
        for (int j = 0; j < 2; j++) {
            int action = (j ? Minus : Plus) + i;
            [self zone:R(x + w - 28, 113 + 32 * j, 28, 32) code:action];
            icon(j ? @"chevron.down" : @"chevron.up", x + w - 15, 131 + 28 * j, 10,
                 hot == action ? accent : muted);
        }
    }
}
- (void)audioButton {
    BOOL silent = !getN(sound);
    [self button:Audio
            rect:R(18, 236, 103, 44)
            text:silent ? @"静音" : @"有声"
             sym:silent ? @"bell.slash.fill" : @"speaker.wave.2.fill"
           style:1];
    icon(@"chevron.down", 108, 258, 8, muted);
}
- (void)timerView:(double)t {
    if (!timerSet()) {
        [self digits:NO];
        for (int i = 0; i < 5; i++) {
            NSRect r = R(18 + i * 66, 190, 60, 29);
            [self button:Preset + i
                    rect:r
                    text:F(@"%d 分", preset[i])
                     sym:nil
                   style:getN(length) == 60 * preset[i] ? 3 : 1];
        }
        [self audioButton];
        [self button:Start rect:R(131, 236, 211, 44) text:@"开始倒计时" sym:@"play.fill" style:2];
        if (!getN(length))
            box(R(131, 236, 211, 44), 14, [bg colorWithAlphaComponent:.58]);
    } else {
        double n = leftAt(steadyNow());
        number(duration(ceil(n), YES), 180, 144, 44, fg);
        box(R(28, 185, 304, 5), 2.5, subtle);
        box(R(28, 185, MAX(5, 304 * n / MAX(1., getN(length))), 5), 2.5, accent);
        txt(running() ? F(@"%@ 结束", clockStr(parts([NSDate dateWithTimeIntervalSince1970:t + n]), YES))
                      : @"已暂停",
            180, 209, 12, muted);
        [self button:Clear rect:R(18, 236, 97, 44) text:@"取消" sym:nil style:1];
        [self button:Audio
                rect:R(124, 236, 46, 44)
                text:nil
                 sym:getN(sound) ? @"speaker.wave.2.fill" : @"bell.slash.fill"
               style:1];
        [self button:Start
                rect:R(179, 236, 163, 44)
                text:running() ? @"暂停" : @"继续"
                 sym:running() ? @"pause.fill" : @"play.fill"
               style:2];
    }
}
- (void)stopwatch:(double)t {
    double n = elapsed(steadyNow());
    int minutes = (int)n / 60;
    number(F(@"%02d:%02d.%02d", minutes, (int)n % 60, (int)(n * 100) % 100), 180, 149,
           minutes > 999 ? 36 : 48, fg);
    for (int i = 0; i < 51; i++) {
        CGFloat h = i % 5 == 0 ? 13 : 6;
        line(30 + i * 6, 202 - h / 2, 30 + i * 6, 202 + h / 2, 1.6,
             i <= fmod(n, 60) * 50 / 60 ? accent : subtle);
    }
    BOOL go = getN(since) > 0;
    [self button:Clear rect:R(18, 236, 117, 44) text:@"归零" sym:@"arrow.counterclockwise" style:1];
    [self button:Start
            rect:R(145, 236, 197, 44)
            text:go      ? @"暂停"
                 : n > 0 ? @"继续"
                         : @"开始计时"
             sym:go ? @"pause.fill" : @"play.fill"
           style:2];
}
- (void)toggle:(int)a x:(int)x y:(int)y on:(BOOL)on {
    [self zone:R(x - 4, y - 14, 46, 28) code:a];
    box(R(x, y - 10, 36, 21), 10.5, on ? accent : subtle);
    box(R(x + (on ? 17 : 3), y - 7.5, 16, 16), 8, on ? onAccent : muted);
}
- (void)alarmView:(double)t {
    BOOL active = alarmSet();
    double deadline = active ? getN(alarm) : nextAlarm(t, getN(ah), getN(am));
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:deadline];
    NSString *day = [NSCalendar.currentCalendar isDateInToday:date] ? @"今天" : @"明天";
    if (!active)
        [self digits:YES];
    else {
        icon(@"alarm.fill", 92, 143, 25, accent);
        number(clockStr(parts(date), NO), 203, 142, 43, fg);
    }
    int minutes = ceil((deadline - t) / 60);
    NSString *diff = minutes >= 60 ? (minutes % 60 ? F(@"%d 小时 %d 分", minutes / 60, minutes % 60)
                                                   : F(@"%d 小时", minutes / 60))
                                   : F(@"%d 分钟", minutes);
    label(F(@"%@ · %@后", day, diff), 21, 202, 13, active ? accent : muted, NSFontWeightMedium, NO, NO);
    txt(@"每天重复", 261, 202, 13, fg);
    [self toggle:Daily x:303 y:202 on:getN(daily)];
    [self audioButton];
    [self button:Start
            rect:R(131, 236, 211, 44)
            text:active ? @"关闭闹钟" : @"设置闹钟"
             sym:active ? @"alarm.waves.left.and.right.fill" : @"alarm.fill"
           style:active ? 3 : 2];
}
- (void)prefsView {
    for (int i = 0; i < 5; i++) {
        int x = 18 + i * 66;
        NSColor *b = rgb(palette[i][0]), *f = rgb(palette[i][1]);
        [self zone:R(x, 58, 60, 38) code:Theme + i];
        box(R(x, 58, 60, 38), 12, b);
        BOOL selected = getN(back) == palette[i][0] && getN(text) == palette[i][1];
        rim(R(x, 58, 60, 38), 12, selected ? 2 : 1, selected ? accent : hot == Theme + i ? muted : subtle);
        number(@"12:30", x + 30, 77, 14, f);
    }
    for (int i = 0; i < 2; i++) {
        int x = 18 + i * 167;
        int a = i ? Paper : Ink;
        [self button:a rect:R(x, 109, 157, 40) text:nil sym:nil style:1];
        txt(i ? @"背景颜色" : @"字体颜色", x + 46, 129, 13, fg);
        box(R(x + 103, 120, 34, 18), 6, i ? bg : fg);
        rim(R(x + 103, 120, 34, 18), 6, 1, muted);
    }
    label(@"显示秒数", 20, 174, 13, fg, NSFontWeightMedium, NO, NO);
    [self toggle:Seconds x:303 y:174 on:getN(seconds)];
    line(20, 196, 340, 196, 1, subtle);
    label(@"提醒图案", 20, 223, 13, fg, NSFontWeightMedium, NO, NO);
    for (int i = 0; i < 4; i++) {
        [self button:Motif + i
                rect:R(151 + i * 49, 207, 43, 32)
                text:nil
                 sym:motifs[i]
               style:getN(symbol) == i ? 3 : 1];
    }
    label(@"提醒声音", 20, 263, 13, fg, NSFontWeightMedium, NO, NO);
    [self button:Audio
            rect:R(151, 246, 190, 34)
            text:getN(sound) ? tones[(int)getN(tone)] : @"静音"
             sym:getN(sound) ? @"speaker.wave.2.fill" : @"bell.slash.fill"
           style:1];
    icon(@"chevron.down", 323, 263, 10, muted);
    [self button:ResetColors rect:R(18, 296, 128, 39) text:@"恢复默认配色" sym:nil style:1];
    [self button:Test rect:R(155, 296, 187, 39) text:@"预览提醒" sym:@"play.fill" style:2];
}
- (void)alertView:(double)t {
    BOOL test = ringing() == 8;
    CGFloat a = sin((steadyNow() - ringAt) * 4) * .5 + .5;
    CGFloat r = 34 + a * 6;
    box(R(180 - r, 68 - r, 2 * r, 2 * r), r, mix(bg, .05 + a * .05, accent));
    box(R(152, 40, 56, 56), 28, mix(bg, .16, accent));
    icon(motifs[(int)getN(symbol)], 180, 68, 27, accent);
    NSString *s = test                   ? @"提醒预览"
                  : (ringing() & 3) == 3 ? @"倒计时结束 · 闹钟响了"
                  : ringing() & 2        ? @"闹钟时间到"
                  : ringing() & 1        ? @"倒计时结束"
                                         : @"稍后提醒";
    txt(s, 180, 131, 21, fg);
    number(clockStr(parts([NSDate date]), NO), 180, 163, 17, muted);
    if (audio.playing)
        [self button:Hush rect:R(303, 15, 40, 36) text:nil sym:@"speaker.slash.fill" style:1];
    if (!test)
        [self button:Snooze rect:R(18, 197, 148, 43) text:@"5 分钟后提醒" sym:nil style:1];
    [self button:Clear
            rect:R(test ? 18 : 176, 197, test ? 324 : 166, 43)
            text:test ? @"结束预览" : @"知道了"
             sym:nil
           style:2];
}
- (NSString *)compactText:(double)t {
    if (timerSet())
        return duration(ceil(leftAt(steadyNow())), NO);
    if (getN(since))
        return duration((int)elapsed(steadyNow()), NO);
    return clockStr(parts([NSDate dateWithTimeIntervalSince1970:t]), getN(seconds));
}
- (BOOL)hasReminder {
    return alarmSet() || getN(snooze) > 0;
}
- (void)compact:(double)t {
    CGFloat y = NSMidY(self.bounds), x = 23;
    [self zone:self.bounds code:Expand];
    NSDateComponents *face = nil;
    if (timerSet()) {
        dial(x, y, 8.5, leftAt(steadyNow()) / MAX(1., getN(length)), nil);
        if (!running())
            icon(@"pause.fill", x, y, 7, accent);
    } else if (getN(since))
        icon(@"stopwatch", x, y, 16, accent);
    else {
        face = parts([NSDate dateWithTimeIntervalSince1970:t]);
        dial(x, y, 8, 0, face);
    }
    NSString *s = face ? clockStr(face, getN(seconds)) : [self compactText:t];
    label(s, 42, y, 16, fg, NSFontWeightSemibold, YES, NO);
    CGFloat end = self.bounds.size.width - 19;
    if (hover) {
        icon(@"chevron.down", end, y, 10, muted);
        end -= 21;
    }
    if ([self hasReminder])
        icon(getN(sound) ? @"alarm.fill" : @"bell.slash.fill", end, y, 12, accent);
}
- (void)drawRect:(NSRect)dirty {
    count = 0;
    double t = NOW;
#ifdef MEASURE
    [self recordDraw:t];
#endif
    NSRect r = NSInsetRect(self.bounds, .5, .5);
    CGFloat radius = opened ? 24 : r.size.height * .5;
    box(r, radius, bg);
    rim(r, radius, 1, (!opened && hover) ? mix(bg, .55, accent) : subtle);
    if (!opened) {
        [self compact:t];
        return;
    }
    if (ringing()) {
        [self alertView:t];
        return;
    }
    [self header:parts([NSDate dateWithTimeIntervalSince1970:t])];
    if (preferences) {
        [self prefsView];
        return;
    }
    [self tabs];
    switch (currentPage()) {
    case Down:
        [self timerView:t];
        break;
    case Watch:
        [self stopwatch:t];
        break;
    case Alarm:
        [self alarmView:t];
        break;
    }
}
- (NSScreen *)screen {
    for (NSScreen *s in NSScreen.screens)
        if ([s.deviceDescription[@"NSScreenNumber"] intValue] == getN(screenID))
            return s;
    return NSScreen.screens.firstObject;
}
- (void)position {
    NSScreen *screen = [self screen];
    if (!screen)
        return;
    CGFloat width = W, height = ringing() ? 259 : preferences ? 353 : H;
    if (!opened) {
        NSString *s = [self compactText:NOW];
        CGFloat size = [s sizeWithAttributes:@{
                           NSFontAttributeName :
                               [NSFont monospacedDigitSystemFontOfSize:16 weight:NSFontWeightSemibold]
                       }]
                           .width;
        width = ceil(59 + size + ([self hasReminder] ? 21 : 0) + (hover ? 21 : 0));
        height = hover ? 39 : 35;
    }
    CGFloat top = MIN(NSMaxY(screen.visibleFrame), NSMaxY(screen.frame) - screen.safeAreaInsets.top);
    NSRect rect = R(round(NSMidX(screen.frame) - width / 2), top - 5 - height, width, height);
    if (!NSEqualRects(panel.frame, rect)) {
        [panel setFrame:rect display:NO];
        [panel invalidateShadow];
    }
}
- (void)update {
    [self position];
    self.needsDisplay = YES;
    [self schedule];
}
- (void)schedule {
    if (!pulse) {
        pulse = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, DISPATCH_TIMER_STRICT,
                                       dispatch_get_main_queue());
        __weak Island *weak = self;
        dispatch_source_set_event_handler(pulse, ^{
            [weak tick:nil];
        });
        dispatch_activate(pulse);
    }
    // Always calculate a fresh deadline. Late frames never shift the next tick.
    double wall = NOW, steady = steadyNow();
    BOOL face = opened || (!timerSet() && !getN(since));
    double calendarTarget = face ? floor(wall) + 1. : INFINITY;
    if (alarmSet())
        calendarTarget = MIN(calendarTarget, getN(alarm));
    double intervalTarget = INFINITY;
    if (getN(snooze))
        intervalTarget = snoozeEnd;
    if (running()) {
        double left = countdownEnd - steady;
        double target = countdownEnd - MAX(0., ceil(left) - 1.);
        intervalTarget = MIN(intervalTarget, target);
    }
    if (getN(since) && !timerSet() && !opened)
        intervalTarget = MIN(intervalTarget, steady + 1. - fmod(elapsed(steady), 1.));
    if (opened && !preferences && currentPage() == Watch && getN(since) && !ringing())
        intervalTarget = MIN(intervalTarget, steady + 1. / 30.);
    if (ringing() && steady - ringAt < 30.)
        intervalTarget = MIN(intervalTarget, steady + 1. / 15.);
    dispatch_time_t target = DISPATCH_TIME_FOREVER;
    if (isfinite(calendarTarget) && calendarTarget - wall <= intervalTarget - steady) {
        struct timespec ts = {.tv_sec = (time_t)floor(calendarTarget),
                              .tv_nsec = (long)((calendarTarget - floor(calendarTarget)) * 1e9)};
        target = dispatch_walltime(&ts, 0);
    } else if (isfinite(intervalTarget)) {
        target = dispatch_time(DISPATCH_TIME_NOW, (int64_t)(MAX(0., intervalTarget - steadyNow()) * 1e9));
    }
    dispatch_source_set_timer(pulse, target, DISPATCH_TIME_FOREVER, 0);
}
- (void)tick:(id)sender {
    double now = NOW;
#ifdef MEASURE
    [self recordTick:now];
#endif
    if (checkTime(now)) {
        [self showAlert];
        return;
    }
    double age = steadyNow() - ringAt;
    if (ringing() && age >= 30 && audio)
        [self silence];
    if (ringing() == 8 && age >= 10) {
        [self dismiss:NO];
        return;
    }
    [self schedule];
    if (!opened && (timerSet() || getN(since)))
        [self position];
    self.needsDisplay = YES;
    if (!opened || (!preferences && currentPage() != Watch))
        [self displayIfNeeded];
}
- (void)open {
    hover = NO;
    opened = YES;
    hot = pressed = 0;
    focus = -1;
    panel.wantsInput = YES;
    [self update];
    [panel makeKeyAndOrderFront:nil];
    [panel makeFirstResponder:self];
    if (!outside) {
        __weak Island *weak = self;
        outside = [NSEvent
            addGlobalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown |
                                                  NSEventMaskOtherMouseDown
                                          handler:^(NSEvent *e) {
                                              Island *s = weak;
                                              if (s && !s->inMenu && !s->picking && !ringing())
                                                  [s closePanel];
                                          }];
    }
}
- (void)closePanel {
    if (ringing())
        return;
    if (picking)
        [self finishColor];
    opened = preferences = hover = NO;
    hot = pressed = 0;
    focus = -1;
    if (outside) {
        [NSEvent removeMonitor:outside];
        outside = nil;
    }
    panel.wantsInput = NO;
    if (panel.isKeyWindow) {
        [panel orderOut:nil];
        [self update];
        [panel orderFrontRegardless];
    } else
        [self update];
}
- (void)silence {
    [audio stop];
    audio = nil;
}
- (void)showAlert {
    if (picking)
        [self finishColor];
    [currentMenu cancelTracking];
    [self silence];
    ringAt = steadyNow();
    if (getN(sound)) {
        audio = [NSSound soundNamed:tones[(int)getN(tone)]];
        audio.loops = ringing() != 8;
        [audio play];
    }
    [self open];
    [panel orderFrontRegardless];
}
- (void)dismiss:(BOOL)snooze {
    BOOL test = ringing() == 8;
    if (snooze) {
        snoozeEnd = steadyNow() + 300;
        put(snooze, NOW + 300);
    }
    [self silence];
    put(ring, 0);
    if (test)
        [self update];
    else
        [self closePanel];
}
- (void)finishColor {
    picking = NO;
    NSColorPanel *c = NSColorPanel.sharedColorPanel;
    [c setTarget:nil];
    [c orderOut:nil];
    [panel makeKeyAndOrderFront:nil];
}
- (void)chooseColor:(BOOL)text {
    NSColorPanel *c = NSColorPanel.sharedColorPanel;
    editingText = text;
    picking = YES;
    [c setTarget:nil];
    c.showsAlpha = NO;
    c.color = text ? fg : bg;
    c.continuous = YES;
    c.level = panel.level + 1;
    [c setTarget:self];
    [c setAction:@selector(changedColor:)];
    [NSApp activateIgnoringOtherApps:YES];
    [c makeKeyAndOrderFront:nil];
}
- (void)changedColor:(NSColorPanel *)sender {
    if (!picking)
        return;
    if (editingText)
        put(text, hex(sender.color));
    else
        put(back, hex(sender.color));
    colors();
    [self update];
}
- (void)colorClosed:(NSNotification *)n {
    if ([n.object isKindOfClass:NSColorPanel.class])
        picking = NO;
}
- (void)addItem:(NSMenu *)menu title:(NSString *)title action:(NSInteger)a checked:(BOOL)checked {
    NSMenuItem *it = [menu addItemWithTitle:title action:@selector(menuClick:) keyEquivalent:@""];
    it.tag = a;
    it.target = self;
    it.state = checked ? NSControlStateValueOn : NSControlStateValueOff;
}
- (void)menuClick:(NSMenuItem *)item {
    [self act:(int)item.tag];
}
- (void)menu:(BOOL)sounds {
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
    if (sounds) {
        [self addItem:menu title:@"静音 · 仅显示图案" action:Sound checked:!getN(sound)];
        [menu addItem:NSMenuItem.separatorItem];
        for (int i = 0; i < (int)tones.count; i++)
            [self addItem:menu title:tones[i] action:Tone + i checked:getN(sound) && i == getN(tone)];
    } else {
        [self addItem:menu title:@"外观与提醒…" action:Settings checked:NO];
        [self addItem:menu title:@"显示秒数" action:Seconds checked:getN(seconds)];
        if (getN(snooze))
            [self addItem:menu title:@"取消 5 分钟后提醒" action:AlarmOn checked:NO];
        [menu addItem:NSMenuItem.separatorItem];
        [self addItem:menu title:@"跟随主屏幕" action:Screen checked:!getN(screenID)];
        NSInteger i = 0;
        for (NSScreen *s in NSScreen.screens) {
            [self addItem:menu
                    title:F(@"显示在 %@", s.localizedName)
                   action:Display + i++
                  checked:getN(screenID) == [s.deviceDescription[@"NSScreenNumber"] intValue]];
        }
        [menu addItem:NSMenuItem.separatorItem];
        [self addItem:menu title:@"退出时岛" action:Quit checked:NO];
    }
    currentMenu = menu;
    inMenu = YES;
    NSPoint pt = [self convertPoint:panel.mouseLocationOutsideOfEventStream fromView:nil];
    [menu popUpMenuPositioningItem:nil atLocation:P(MAX(pt.x - 32, 0), pt.y + 7) inView:self];
    currentMenu = nil;
    inMenu = NO;
    hot = 0;
    if (!opened)
        hover = NO;
    [self update];
}
- (void)setPart:(int)i number:(int)n {
    int max = i ? 60 : currentPage() == Alarm ? 24 : 100;
    n = (n % max + max) % max;
    if (currentPage() == Alarm) {
        if (i)
            put(am, n);
        else
            put(ah, n);
    } else {
        int step = i == 0 ? 3600 : i == 1 ? 60 : 1;
        put(length, getN(length) + step * (n - [self value:i]));
    }
}
- (void)step:(int)i amount:(int)amount {
    [self setPart:i number:[self value:i] + amount];
    focus = i;
    firstDigit = -1;
}
- (void)act:(int)a {
    double t = NOW, steady = steadyNow();
    if (a == Quit) {
        [NSApp terminate:nil];
        return;
    }
    if (ringing()) {
        if (a == Hush) {
            [self silence];
            [self update];
        }
        if (a == Clear || a == Snooze)
            [self dismiss:a == Snooze];
        return;
    }
    if (checkTime(t)) {
        [self showAlert];
        return;
    }
    if (a == Expand) {
        [self open];
        return;
    }
    if (a == Close) {
        [self closePanel];
        return;
    }
    if (a == More || a == Audio) {
        [self menu:a == Audio];
        return;
    }
    focus = -1;
    firstDigit = -1;
    if (a == Settings) {
        if (picking)
            [self finishColor];
        preferences = (!preferences || inMenu);
        [self open];
        return;
    }
    if (a == Ink || a == Paper) {
        [self chooseColor:a == Ink];
        return;
    }
    if (picking)
        [self finishColor];
    if (a >= Display) {
        NSInteger i = a - Display;
        if (i < (NSInteger)NSScreen.screens.count)
            put(screenID, [NSScreen.screens[i].deviceDescription[@"NSScreenNumber"] intValue]);
    } else if (a >= Motif)
        put(symbol, a - Motif);
    else if (a >= Tone) {
        put(tone, a - Tone);
        put(sound, 1);
    } else if (a >= Theme || a == ResetColors) {
        int idx = a == ResetColors ? 0 : a - Theme;
        put(back, palette[idx][0]);
        put(text, palette[idx][1]);
        colors();
    } else if (a >= Minus)
        [self step:a - Minus amount:-1];
    else if (a >= Plus)
        [self step:a - Plus amount:1];
    else if (a >= Digit)
        focus = a - Digit;
    else if (a >= Preset)
        put(length, 60 * preset[a - Preset]);
    else if (a >= Tab)
        put(page, a - Tab);
    else
        switch (a) {
        case Sound:
            put(sound, 0);
            break;
        case Screen:
            put(screenID, 0);
            break;
        case Seconds:
            put(seconds, !getN(seconds));
            break;
        case AlarmOn:
            put(snooze, 0);
            break;
        case Daily:
            put(daily, !getN(daily));
            break;
        case Test:
            put(ring, 8);
            [self showAlert];
            return;
        case Start:
            switch (currentPage()) {
            case Down:
                if (running()) {
                    put(left, leftAt(steady));
                    put(end, 0);
                } else if (getN(length) > 0) {
                    double remaining = getN(left) ?: getN(length);
                    countdownEnd = steady + remaining;
                    put(end, t + remaining);
                    put(left, 0);
                }
                break;
            case Watch:
                if (getN(since)) {
                    put(total, elapsed(steady));
                    put(since, 0);
                } else {
                    watchStart = steady;
                    put(since, t);
                }
                break;
            case Alarm:
                if (alarmSet())
                    put(alarm, 0);
                else {
                    setAlarm(t);
                    [self closePanel];
                    return;
                }
                break;
            }
            break;
        case Clear:
            if (currentPage() == Down) {
                put(end, 0);
                put(left, 0);
            }
            if (currentPage() == Watch) {
                put(since, 0);
                put(total, 0);
            }
            break;
        }
    [self update];
}
- (void)rightMouseDown:(NSEvent *)e {
    if (!ringing())
        [self menu:NO];
}
- (void)mouseEntered:(NSEvent *)e {
    if (!opened && !inMenu) {
        hover = YES;
        [self update];
    }
}
- (void)mouseExited:(NSEvent *)e {
    if (inMenu)
        return;
    hover = NO;
    hot = 0;
    [NSCursor.arrowCursor set];
    [self update];
}
- (int)codeAt:(NSEvent *)e {
    return [self hit:[self convertPoint:e.locationInWindow fromView:nil]];
}
- (void)mouseMoved:(NSEvent *)e {
    int a = [self codeAt:e];
    if (hot != a) {
        hot = a;
        self.needsDisplay = YES;
    }
    [((a >= Digit && a < Plus) ? NSCursor.IBeamCursor
      : a                      ? NSCursor.pointingHandCursor
                               : NSCursor.arrowCursor) set];
}
- (void)mouseDown:(NSEvent *)e {
    if (e.modifierFlags & NSEventModifierFlagControl) {
        [self rightMouseDown:e];
        return;
    }
    pressed = hot = [self codeAt:e];
    self.needsDisplay = YES;
}
- (void)mouseUp:(NSEvent *)e {
    int a = [self codeAt:e];
    BOOL match = a == pressed;
    pressed = 0;
    if (match)
        [self act:a];
    self.needsDisplay = YES;
}
- (void)scrollWheel:(NSEvent *)e {
    int a = [self codeAt:e];
    if (a < Digit || a >= Theme || e.momentumPhase)
        return;
    if (e.phase == NSEventPhaseBegan)
        scrollSum = 0;
    scrollSum += e.scrollingDeltaY / (e.hasPreciseScrollingDeltas ? 12. : 1.);
    int delta = trunc(scrollSum);
    if (!delta)
        return;
    scrollSum -= delta;
    [self step:a % 10 amount:delta];
    [self update];
}
- (void)keyDown:(NSEvent *)e {
    if (!opened)
        return;
    if (e.keyCode == 53) {
        if (ringing())
            [self dismiss:NO];
        else
            [self closePanel];
        return;
    }
    if (e.keyCode == 36 || e.keyCode == 76 || e.keyCode == 49) {
        if (!preferences || ringing())
            [self act:ringing() ? Clear : Start];
        return;
    }
    if (preferences || ringing())
        return;
    if ((currentPage() == Down && !timerSet()) || (currentPage() == Alarm && !alarmSet())) {
        int n = currentPage() == Alarm ? 2 : 3;
        if (e.keyCode == 48 || e.keyCode == 123 || e.keyCode == 124) {
            BOOL back =
                e.keyCode == 123 || (e.keyCode == 48 && (e.modifierFlags & NSEventModifierFlagShift));
            focus = focus < 0 ? (back ? n - 1 : 0) : (focus + n + (back ? -1 : 1)) % n;
            firstDigit = -1;
        } else if (focus >= 0) {
            if (e.keyCode == 126 || e.keyCode == 125)
                [self step:(int)focus amount:e.keyCode == 126 ? 1 : -1];
            else if (e.keyCode == 51) {
                [self setPart:(int)focus number:0];
                firstDigit = -1;
            } else if (e.charactersIgnoringModifiers.length == 1) {
                unichar c = [e.charactersIgnoringModifiers characterAtIndex:0];
                if (c < '0' || c > '9')
                    return;
                int v = c - '0';
                int max = focus ? 59 : currentPage() == Alarm ? 23 : 99;
                BOOL second = firstDigit != -1 && steadyNow() - firstAt < 3;
                if (second && firstDigit * 10 + v <= max)
                    v += firstDigit * 10;
                [self setPart:(int)focus number:v];
                if (second || v > max / 10) {
                    firstDigit = -1;
                    focus = (focus + 1) % n;
                } else {
                    firstDigit = v;
                    firstAt = steadyNow();
                }
            }
        }
        [self update];
    }
}
- (void)screenChanged:(NSNotification *)info {
    [self update];
}
- (void)wake:(NSNotification *)info {
    if (getN(alarm) > NOW && [info.name isEqualToString:NSSystemTimeZoneDidChangeNotification])
        setAlarm(NOW);
    saveIntervals();
    [self tick:nil];
    [self update];
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)flag {
    [self open];
    return YES;
}
- (void)applicationWillTerminate:(NSNotification *)note {
    [self silence];
    if (ringing() == 8)
        put(ring, 0);
    if (getN(since)) {
        put(total, elapsed(steadyNow()));
        put(since, 0);
    }
    saveIntervals();
    [D synchronize];
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    tones = @[ @"Glass", @"Ping", @"Hero", @"Submarine", @"Funk", @"Tink" ];
    motifs = @[ @"bell.fill", @"sun.max.fill", @"cup.and.saucer.fill", @"sparkles" ];
    NSDateComponents *ahead = parts([NSDate dateWithTimeIntervalSinceNow:3600]);
    [D registerDefaults:@{
        @"seconds" : @YES,
        @"sound" : @YES,
        @"length" : @1500,
        @"back" : @(palette[0][0]),
        @"text" : @(palette[0][1]),
        @"ah" : @(ahead.hour),
        @"am" : @(ahead.minute)
    }];
    if (ringing() == 8)
        put(ring, 0);
    put(ah, getN(ah));
    put(am, getN(am));
    restoreIntervals();
    colors();
    focus = firstDigit = -1;
    panel = [[IslandPanel alloc]
        initWithContentRect:R(0, 0, 134, 35)
                  styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                    backing:NSBackingStoreBuffered
                      defer:NO];
    panel.title = @"时岛";
    panel.opaque = NO;
    panel.backgroundColor = NSColor.clearColor;
    panel.hasShadow = YES;
    panel.hidesOnDeactivate = NO;
    panel.releasedWhenClosed = NO;
    panel.level = NSStatusWindowLevel;
    panel.acceptsMouseMovedEvents = YES;
    panel.collectionBehavior =
        NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary |
        NSWindowCollectionBehaviorStationary | NSWindowCollectionBehaviorIgnoresCycle;
    panel.contentView = self;
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    [nc addObserver:self
           selector:@selector(screenChanged:)
               name:NSApplicationDidChangeScreenParametersNotification
             object:nil];
    [nc addObserver:self selector:@selector(colorClosed:) name:NSWindowWillCloseNotification object:nil];
    [nc addObserver:self selector:@selector(wake:) name:NSSystemTimeZoneDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(wake:) name:NSSystemClockDidChangeNotification object:nil];
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self
                                                       selector:@selector(wake:)
                                                           name:NSWorkspaceDidWakeNotification
                                                         object:nil];
#ifdef MEASURE
    panel.alphaValue = 0;
    panel.ignoresMouseEvents = YES;
#endif
    [self update];
    [panel orderFrontRegardless];
    checkTime(NOW);
    if (ringing())
        [self showAlert];
#ifdef MEASURE
    [self beginMeasurement];
#endif
#ifdef VERIFY
    [self performSelector:@selector(verify) withObject:nil afterDelay:0.25];
#endif
}
#ifdef VERIFY
#include "Verify.inc"
#endif
#ifdef MEASURE
#include "Timing.inc"
#endif
@end
int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        Island *island = [[Island alloc] initWithFrame:R(0, 0, 134, 35)];
        app.delegate = island;
        [app run];
    }
    return 0;
}
