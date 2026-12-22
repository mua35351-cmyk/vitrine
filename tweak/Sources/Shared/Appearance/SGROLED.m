#import "Core/SGCore.h"
#import "SGROLED.h"

NSInteger SGROLEDLevel(void) {
    NSInteger level = SGInt(SGKeyOLEDLevel, 0);
    return level < 0 || level > 3 ? 0 : level;
}

CGFloat SGROLEDWhiteLevel(void) {
    static const CGFloat levels[] = {
        0.0,          // Pure OLED black
        5.0 / 255.0,  // Soft OLED
        10.0 / 255.0, // Deep black
        18.0 / 255.0, // Classic dark
    };
    return levels[SGROLEDLevel()];
}

NSArray<NSString *> *SGROLEDLevelNames(void) {
    return @[@"Pure OLED", @"Soft OLED", @"Deep black", @"Classic dark"];
}
