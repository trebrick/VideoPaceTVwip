#import "XXXRootListController.h"
#import <notify.h>

#define PREFS_PATH @"/var/mobile/Library/Preferences/com.trebrick.videopacetv.plist"
#define NOTIFY_NAME "com.trebrick.videopacetv/ReloadPrefs"

@interface XXXRootListController ()
@property (nonatomic, strong) NSMutableDictionary *prefs;
@end

@implementation XXXRootListController

- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = @"VideoPaceTV";
        _prefs = [NSMutableDictionary dictionaryWithContentsOfFile:PREFS_PATH] ?: [NSMutableDictionary dictionary];
        if (!_prefs[@"Enabled"]) _prefs[@"Enabled"] = @YES;
        if (!_prefs[@"GesturesEnabled"]) _prefs[@"GesturesEnabled"] = @YES;
        if (!_prefs[@"DefaultRate"]) _prefs[@"DefaultRate"] = @1.0f;
    }
    return self;
}

- (NSArray<TSKSettingGroup *> *)loadSettingGroups {
    TSKSettingItem *enableItem = [TSKSettingItem toggleItemWithTitle:@"Enable VideoPaceTV"
                                                         description:@"Override playback rate in all UIKit/AVFoundation apps."
                                                   representedObject:self
                                                             keyPath:@"enabledPref"
                                                             onTitle:@"On"
                                                            offTitle:@"Off"];

    TSKSettingItem *gestureItem = [TSKSettingItem toggleItemWithTitle:@"Siri Remote Hold Gestures"
                                                          description:@"Hold Play/Pause or Up/Down on the Siri Remote to cycle playback speed."
                                                    representedObject:self
                                                              keyPath:@"gesturesPref"
                                                              onTitle:@"On"
                                                             offTitle:@"Off"];

    TSKSettingItem *rateItem = [TSKSettingItem multiValueItemWithTitle:@"Default Playback Speed"
                                                           description:@"Set the starting playback speed for videos."
                                                     representedObject:self
                                                               keyPath:@"defaultRatePref"
                                                       availableValues:@[@0.75f, @1.0f, @1.25f, @1.5f, @2.0f]];

    TSKSettingGroup *mainGroup = [TSKSettingGroup groupWithTitle:@"Playback Controls"
                                                    settingItems:@[enableItem, gestureItem, rateItem]];
    return @[mainGroup];
}

// KVC Getters & Setters bound to TSKSettingItem keyPaths
- (NSNumber *)enabledPref {
    return self.prefs[@"Enabled"];
}

- (void)setEnabledPref:(NSNumber *)value {
    self.prefs[@"Enabled"] = value;
    [self savePrefs];
}

- (NSNumber *)gesturesPref {
    return self.prefs[@"GesturesEnabled"];
}

- (void)setGesturesPref:(NSNumber *)value {
    self.prefs[@"GesturesEnabled"] = value;
    [self savePrefs];
}

- (NSNumber *)defaultRatePref {
    return self.prefs[@"DefaultRate"];
}

- (void)setDefaultRatePref:(NSNumber *)value {
    self.prefs[@"DefaultRate"] = value;
    [self savePrefs];
}

- (void)savePrefs {
    [self.prefs writeToFile:PREFS_PATH atomically:YES];
    notify_post(NOTIFY_NAME);
}

@end
