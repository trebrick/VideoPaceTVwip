#import <UIKit/UIKit.h>

@interface TSKSettingGroup : NSObject
+ (instancetype)groupWithTitle:(NSString *)title settingItems:(NSArray *)items;
@end

@interface TSKSettingItem : NSObject
+ (instancetype)toggleItemWithTitle:(NSString *)title description:(NSString *)desc representedObject:(id)obj keyPath:(NSString *)keyPath onTitle:(NSString *)onTitle offTitle:(NSString *)offTitle;
+ (instancetype)multiValueItemWithTitle:(NSString *)title description:(NSString *)desc representedObject:(id)obj keyPath:(NSString *)keyPath availableValues:(NSArray *)values;
@end

@interface TSKViewController : UIViewController
- (NSArray *)loadSettingGroups;
- (void)reloadSettingsIfNeeded;
@end

@interface XXXRootListController : TSKViewController
@end
