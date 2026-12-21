static double lastTick, goal;
static int samples, frames, mismatches;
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
    // Compare Foundation and libc at the same instant, even across a second boundary.
    time_t secs = (time_t)floor(now);
    struct tm local;
    localtime_r(&secs, &local);
    char v[32];
    strftime(v, sizeof(v), "%H:%M:%S", &local);
    NSString *result = [self compactText:now];
    if (![result isEqualToString:[NSString stringWithUTF8String:v]])
        mismatches++;
    fprintf(stderr, "draw %d %.6f %s %s\n", frames, (now - floor(lastTick)) * 1000., v, result.UTF8String);
    lastTick = 0;
}
- (void)report {
    fprintf(stderr, "got %d ticks, %d frames, %d clock mismatches\n", samples, frames, mismatches);
    exit(samples >= 24 && frames >= 24 && mismatches == 0 ? 0 : 1);
}
