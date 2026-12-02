#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <AVKit/AVKit.h>
#import <notify.h>

#define PREFS_PATH @"/var/mobile/Library/Preferences/com.yourname.tvosvideopace.plist"
#define NOTIFY_KEY "com.yourname.tvosvideopace/ReloadPrefs"

static BOOL isEnabled = YES;
static float currentMultiplier = 1.0f;
static BOOL gesturesEnabled = YES;

static void loadPreferences() {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:PREFS_PATH];
    if (prefs) {
        isEnabled = prefs[@"enabled"] ? [prefs[@"enabled"] boolValue] : YES;
        gesturesEnabled = prefs[@"gestures"] ? [prefs[@"gestures"] boolValue] : YES;
        if (prefs[@"defaultSpeed"]) {
            currentMultiplier = [prefs[@"defaultSpeed"] floatValue];
        }
    }
}

// Helper to show a sleek tvOS HUD overlay
static void showSpeedHUD(UIViewController *vc, float speed) {
    if (!vc || !vc.view) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        NSInteger hudTag = 987654;
        UILabel *hud = [vc.view viewWithTag:hudTag];
        if (!hud) {
            hud = [[UILabel alloc] initWithFrame:CGRectMake(vc.view.bounds.size.width - 260, 60, 200, 64)];
            hud.tag = hudTag;
            hud.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.85];
            hud.textColor = [UIColor whiteColor];
            hud.font = [UIFont boldSystemFontOfSize:32];
            hud.textAlignment = NSTextAlignmentCenter;
            hud.layer.cornerRadius = 16;
            hud.layer.masksToBounds = YES;
            [vc.view addSubview:hud];
        }
        hud.text = [NSString stringWithFormat:@"%.2fx", speed];
        hud.alpha = 1.0;

        [NSObject cancelPreviousPerformRequestsWithTarget:hud];
        [UIView animateWithDuration:0.3 delay:1.5 options:UIViewAnimationOptionCurveEaseOut animations:^{
            hud.alpha = 0.0;
        } completion:nil];
    });
}

// Helper to apply speed + fix audio algorithm immediately to active players
static void applySpeedToPlayer(AVPlayer *player) {
    if (!player) return;
    if (player.currentItem) {
        // CRITICAL FIX FOR APPLE TV APP AUDIO (Explained in Section 4)
        player.currentItem.audioTimePitchAlgorithm = AVAudioTimePitchAlgorithmTimeDomain;
    }
    if (player.rate > 0.0f) {
        player.rate = isEnabled ? currentMultiplier : 1.0f;
    }
}

%hook AVPlayer

- (void)setRate:(float)rate {
    if (isEnabled && rate > 0.0f) {
        if (self.currentItem) {
            self.currentItem.audioTimePitchAlgorithm = AVAudioTimePitchAlgorithmTimeDomain;
        }
        %orig(rate * currentMultiplier);
    } else {
        %orig(rate);
    }
}

- (float)rate {
    float origRate = %orig();
    if (isEnabled && origRate > 0.0f && currentMultiplier > 0.0f) {
        // Return normalized rate so native UI scrubbers/timers don't break
        return origRate / currentMultiplier;
    }
    return origRate;
}

- (void)replaceCurrentItemWithPlayerItem:(AVPlayerItem *)item {
    if (item) {
        item.audioTimePitchAlgorithm = AVAudioTimePitchAlgorithmTimeDomain;
    }
    %orig(item);
}

%end

%hook AVPlayerItem

- (void)setAudioTimePitchAlgorithm:(AVAudioTimePitchAlgorithm)algorithm {
    // Force TimeDomain when sped up to prevent silent audio drops on surround/AC3 streams
    if (isEnabled && currentMultiplier != 1.0f) {
        %orig(AVAudioTimePitchAlgorithmTimeDomain);
    } else {
        %orig(algorithm);
    }
}

%end

// Hook AVPlayerViewController for Siri Remote Gestures
%hook AVPlayerViewController

- (void)viewDidLoad {
    %orig();
    if (!gesturesEnabled) return;

    // 1. Double-Tap Play/Pause Button to Cycle Speeds
    UITapGestureRecognizer *doubleTapPlay = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tvvp_cyclePlaybackSpeed:)];
    doubleTapPlay.allowedPressTypes = @[@(UIPressTypePlayPause)];
    doubleTapPlay.numberOfTapsRequired = 2;
    [self.view addGestureRecognizer:doubleTapPlay];

    // 2. Long-Press Play/Pause Button to Reset Speed to 1.0x
    UILongPressGestureRecognizer *longPressPlay = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(tvvp_resetPlaybackSpeed:)];
    longPressPlay.allowedPressTypes = @[@(UIPressTypePlayPause)];
    longPressPlay.minimumPressDuration = 0.8;
    [self.view addGestureRecognizer:longPressPlay];

    // Ensure single-tap Play/Pause waits briefly or doesn't conflict
    for (UIGestureRecognizer *gr in self.view.gestureRecognizers) {
        if ([gr isKindOfClass:[UITapGestureRecognizer class]] && gr != doubleTapPlay) {
            UITapGestureRecognizer *tap = (UITapGestureRecognizer *)gr;
            if ([tap.allowedPressTypes containsObject:@(UIPressTypePlayPause)] && tap.numberOfTapsRequired == 1) {
                [tap requireGestureRecognizerToFail:doubleTapPlay];
            }
        }
    }
}

%new
- (void)tvvp_cyclePlaybackSpeed:(UITapGestureRecognizer *)sender {
    if (!isEnabled || sender.state != UIGestureRecognizerStateEnded) return;

    if (currentMultiplier < 1.25f) {
        currentMultiplier = 1.25f;
    } else if (currentMultiplier < 1.5f) {
        currentMultiplier = 1.5f;
    } else if (currentMultiplier < 2.0f) {
        currentMultiplier = 2.0f;
    } else {
        currentMultiplier = 1.0f;
    }

    applySpeedToPlayer(self.player);
    showSpeedHUD(self, currentMultiplier);
}

%new
- (void)tvvp_resetPlaybackSpeed:(UILongPressGestureRecognizer *)sender {
    if (!isEnabled || sender.state != UIGestureRecognizerStateBegan) return;

    currentMultiplier = 1.0f;
    applySpeedToPlayer(self.player);
    showSpeedHUD(self, currentMultiplier);
}

%end

%ctor {
    loadPreferences();
    int token = 0;
    notify_register_dispatch(NOTIFY_KEY, &token, dispatch_get_main_queue(), ^(int t) {
        loadPreferences();
    });
}
