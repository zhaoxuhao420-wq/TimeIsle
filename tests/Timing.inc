static double lastTick, goal;
static int samples, frames;
- (void)beginMeasurement {
    [self display];
    goal = floor(NOW) + 1;
    [self performSelector:@selector(report) withObject:nil afterDelay:25.1];
}
- (void)recordTick:(double)now {
    if (!goal || now < goal)
        return;
    samples++;
    lastTick = now;
    fprintf(stderr, "tick %d %.6f %.6f\n", samples, now, (now - goal) * 1000.);
    goal = floor(now) + 1;
}
- (void)recordDraw:(double)now {
    if (!lastTick)
        return;
    frames++;
    struct timeval tv;
    gettimeofday(&tv, NULL);
    time_t secs = tv.tv_sec;
    struct tm local;
    localtime_r(&secs, &local);
    char v[32];
    strftime(v, sizeof(v), "%H:%M:%S", &local);
    NSString *result = [self compactText:now];
    fprintf(stderr, "draw %d %.6f %s %s\n", frames, (now - floor(lastTick)) * 1000., v, result.UTF8String);
    lastTick = 0;
}
- (void)report {
    fprintf(stderr, "got %d ticks, %d frames\n", samples, frames);
    exit(samples >= 24 ? 0 : 1);
}
