#import "Core/SGCore.h"
#import "SGRAccent.h"
#import "SGRGlassLook.h"

NSInteger SGRGlassStyle(void) {
    return SGInt(SGRKeyGlassStyle, 0) == 1 ? 1 : 0;
}

NSInteger SGRGlassTintRGB(void) {
    NSInteger rgb = SGInt(SGRKeyGlassTintColor, -1);
    return rgb >= 0 && rgb <= 0xFFFFFF ? rgb : SGRAccentRGB();
}

NSInteger SGRGlassTintStrength(void) {
    return MIN(40, MAX(5, SGInt(SGRKeyGlassTintStrength, 20)));
}

// Before any glass is made: UIKit view code runs after every constructor of the image has finished.
%ctor {
    if (!SGRedesignedUI() || !SGRedesignAvailable()) return;
    UIColor *tint = nil;
    if (SGFlag(SGRKeyGlassTint, NO)) {
        tint = [SGColorRGB(SGRGlassTintRGB()) colorWithAlphaComponent:SGRGlassTintStrength() / 100.0];
    }
    SGGlassSetLook(SGRGlassStyle(), tint, SGFlag(SGRKeyGlassTouch, NO));
}
