// Shared OLED surface levels for both Vitrine looks. The default is pure black; higher levels lift
// the base surface slightly while keeping OLED-friendly dark contrast.
#import <Foundation/Foundation.h>

#define SGKeyOLEDLevel @"spotifyglass.appearance.oledLevel"

NSInteger SGROLEDLevel(void);
CGFloat SGROLEDWhiteLevel(void); // 0.0 to 1.0, suitable for a neutral RGB/gray base surface
NSArray<NSString *> *SGROLEDLevelNames(void);
