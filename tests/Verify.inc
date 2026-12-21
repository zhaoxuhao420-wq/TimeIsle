- (void)snap:(NSString *)name {
    [self display];
    NSRect r = self.bounds;
    NSBitmapImageRep *bitmap = [self bitmapImageRepForCachingDisplayInRect:r];
    [self cacheDisplayInRect:r toBitmapImageRep:bitmap];
    [[bitmap representationUsingType:NSBitmapImageFileTypePNG
                          properties:@{}] writeToFile:F(@"build/snapshots/%@.png", name) atomically:YES];
    fprintf(stderr, "snapshot %s %s\n", name.UTF8String, NSStringFromRect(panel.frame).UTF8String);
}
- (void)memory:(NSString *)phase {
    struct task_vm_info info;
    mach_msg_type_number_t size = TASK_VM_INFO_COUNT;
    if (task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &size) == KERN_SUCCESS)
        fprintf(stderr, "%s phys_footprint %.2f MiB\n", phase.UTF8String, info.phys_footprint / 1048576.);
}
- (void)clickX:(int)x y:(int)y {
    for (int i = 0; i < 2; i++) {
        NSEvent *ev = [NSEvent mouseEventWithType:i ? NSEventTypeLeftMouseUp : NSEventTypeLeftMouseDown
                                         location:[self convertPoint:P(x, y) toView:nil]
                                    modifierFlags:0
                                        timestamp:NSProcessInfo.processInfo.systemUptime
                                     windowNumber:panel.windowNumber
                                          context:nil
                                      eventNumber:7 + i
                                       clickCount:1
                                         pressure:1];
        [panel sendEvent:ev];
    }
}
- (void)verify {
    @try {
        [self memory:@"idle"];
        NSDateComponents *sample = [NSDateComponents new];
        for (int second = 0; second <= 86400; second++) {
            sample.hour = second / 3600 % 24;
            sample.minute = second / 60 % 60;
            sample.second = second % 60;
            NSPoint h, m;
            handDirections(sample, 8, &h, &m);
            double a = atan2(h.x, -h.y), b = atan2(m.x, -m.y);
            NSCAssert(fabs(remainder(a - second * (M_PI / 21600.), 2 * M_PI)) < 1e-10, @"hour angle");
            NSCAssert(fabs(remainder(b - second * (M_PI / 1800.), 2 * M_PI)) < 1e-10, @"minute angle");
        }
        fprintf(stderr, "86401 dial positions OK\n");
        [self snap:@"clock"];
        NSCAssert([self hit:P(45, 13)] == Expand, @"clock region");
        [self clickX:48 y:18];
        [self snap:@"timer"];
        NSCAssert(opened && panel.isKeyWindow, @"input enabled");
        [self clickX:326 y:29];
        NSCAssert(!opened && !panel.isKeyWindow, @"keyboard released");
        [self snap:@"closed"];
        [self clickX:45 y:14];
        [self display];
        [self clickX:149 y:145];
        NSCAssert(focus == 1, @"focus");
        [self keyDown:[NSEvent keyEventWithType:NSEventTypeKeyDown
                                             location:NSZeroPoint
                                        modifierFlags:0
                                            timestamp:0
                                         windowNumber:panel.windowNumber
                                              context:nil
                                           characters:@"7"
                          charactersIgnoringModifiers:@"7"
                                            isARepeat:NO
                                              keyCode:26]];
        NSCAssert(getN(length) == 420, @"keyboard entry");
        [self clickX:327 y:130];
        NSCAssert(getN(length) == 421, @"stepper");

        NSCAssert([self hit:P(205, 255)] == Start, @"start region");
        [self act:Preset + 1];
        [self act:Start];
        NSCAssert(running() && leftAt(steadyNow()) > 298, @"countdown");
        double remaining = leftAt(steadyNow());
        NSCAssert(checkTime(NOW + 7200) == 0 && running(), @"wall-clock jump");
        put(end, NOW - 300);
        NSCAssert(fabs(remaining - leftAt(steadyNow())) < 0.05, @"countdown stability");
        saveIntervals();
        restoreIntervals();
        NSCAssert(fabs(remaining - leftAt(steadyNow())) < 0.05, @"migration");
        [self snap:@"running"];
        [self act:Start];
        NSCAssert(!running() && timerSet(), @"pause");
        [self act:Start];
        NSCAssert(running(), @"resume");
        [self act:Clear];
        NSCAssert(!timerSet(), @"clear");
        [self act:Tab + Watch];
        [self act:Start];
        watchStart = steadyNow() - 91.41;
        put(since, NOW + 3600);
        NSCAssert(fabs(elapsed(steadyNow()) - 91.41) < 0.02, @"stable stopwatch");
        saveIntervals();
        [self snap:@"stopwatch"];
        [self act:Start];
        NSCAssert(elapsed(steadyNow()) > 91 && !getN(since), @"stopwatch");
        [self act:Clear];
        NSCAssert(elapsed(steadyNow()) == 0, @"zero");
        [self act:Tab + Alarm];
        [self snap:@"alarm"];
        [self act:Start];
        NSCAssert(alarmSet() && getN(alarm) > NOW, @"alarm");
        [self act:Expand];
        [self snap:@"active"];
        [self act:Daily];
        [self act:Sound];
        put(alarm, NOW - 1);
        [self tick:nil];
        NSCAssert(ringing() == 2 && getN(alarm) > NOW && !audio, @"repeat and silence");
        [self snap:@"alert"];
        [self act:Snooze];
        NSCAssert(!ringing() && getN(snooze) > NOW, @"snooze");
        NSCAssert(fabs(snoozeEnd - steadyNow() - 300) < 1., @"five-minute snooze");
        [self act:AlarmOn];
        NSCAssert(!getN(snooze), @"cancel snooze");
        [self act:Expand];
        [self act:Start];
        [self act:Daily];
        // Simultaneous deadlines should produce one reminder and clear both events.
        put(end, NOW - 1);
        countdownEnd = steadyNow() - 1;
        put(alarm, NOW - 1);
        [self tick:nil];
        NSCAssert(ringing() == 3 && !timerSet() && !alarmSet() && !audio, @"combined silent alert");
        [self act:Clear];
        [self act:Expand];
        [self act:Settings];
        [self snap:@"prefs"];
        [self act:Theme + 4];
        [self snap:@"light"];
        [self act:ResetColors];
        [self act:Motif + 2];
        [self act:Test];
        [self snap:@"preview"];
        [self act:Clear];
        for (NSString *s in tones)
            NSCAssert([NSSound soundNamed:s] != nil, @"missing alert sound");
        [self act:Settings];
        [self act:Tab + Down];
        put(length, 1);
        [self act:Start];
        [self closePanel];
        [self performSelector:@selector(finish) withObject:nil afterDelay:2.3];
    } @catch (NSException *ex) {
        NSLog(@"%@", ex);
        exit(1);
    }
}
- (void)finish {
    if (ringing() != 1 || audio) {
        fprintf(stderr, "timer failed\n");
        exit(1);
    }
    [self dismiss:NO];
    [self memory:@"after tests"];
    fprintf(stderr, "Tests OK\n");
    [D removePersistentDomainForName:NSBundle.mainBundle.bundleIdentifier
                                         ?: NSProcessInfo.processInfo.processName];
    exit(0);
}
