// KeyGlow — a menu bar app that sets the MacBook keyboard backlight to the
// lowest level at which the LEDs are still on.
//
// Keyboard brightness has no public API, so this uses the KeyboardBrightnessClient
// class from Apple's private CoreBrightness framework, loaded at runtime.

#import <Cocoa/Cocoa.h>
#import <ServiceManagement/ServiceManagement.h>
#include <dlfcn.h>

@interface KeyboardBrightnessClient : NSObject
- (NSArray *)copyKeyboardBacklightIDs;
- (float)brightnessForKeyboard:(unsigned long long)kbID;
- (BOOL)setBrightness:(float)b fadeSpeed:(int)speed commit:(BOOL)commit forKeyboard:(unsigned long long)kbID;
- (BOOL)enableAutoBrightness:(BOOL)on forKeyboard:(unsigned long long)kbID;
- (BOOL)isAutoBrightnessEnabledForKeyboard:(unsigned long long)kbID;
- (BOOL)isKeyboardBuiltIn:(unsigned long long)kbID;
@end

// The smallest value above zero. The hardware has its own floor, so anything this
// small lands on it: the LEDs stay on, as dim as they go.
static const float kFloor = 0.0001f;
static NSString *const kLevelKey = @"level";
static NSString *const kWelcomedKey = @"welcomed";
static NSString *const kRepoURL = @"https://github.com/plexy1/KeyGlow";

@interface AppDelegate : NSObject <NSApplicationDelegate, NSMenuDelegate>
@property (strong) NSStatusItem *item;
@property (strong) KeyboardBrightnessClient *client;
@property (strong) NSMenuItem *statusLine;
@property (strong) NSMenuItem *loginItem;
@end

@implementation AppDelegate

#pragma mark - Backlight

- (NSArray<NSNumber *> *)keyboards {
    NSMutableArray *out = [NSMutableArray array];
    for (NSNumber *n in [self.client copyKeyboardBacklightIDs])
        if ([self.client isKeyboardBuiltIn:n.unsignedLongLongValue]) [out addObject:n];
    return out;
}

- (float)savedLevel {
    float v = [[NSUserDefaults standardUserDefaults] floatForKey:kLevelKey];
    return v > 0 ? v : kFloor;
}

- (void)setLevel:(float)level {
    for (NSNumber *n in [self keyboards]) {
        unsigned long long k = n.unsignedLongLongValue;
        // Otherwise the ambient light sensor overrides the level.
        if ([self.client isAutoBrightnessEnabledForKeyboard:k])
            [self.client enableAutoBrightness:NO forKeyboard:k];
        [self.client setBrightness:level fadeSpeed:0 commit:YES forKeyboard:k];
    }
}

- (void)applyMinimum:(id)sender { [self setLevel:[self savedLevel]]; }

- (void)nudge:(float)factor {
    float v = MIN(1.0f, MAX(kFloor, [self savedLevel] * factor));
    if (factor > 1 && v < 0.002f) v = 0.002f;   // first visible step up from the floor
    if (factor < 1 && v < 0.002f) v = kFloor;
    [[NSUserDefaults standardUserDefaults] setFloat:v forKey:kLevelKey];
    [self setLevel:v];
}
- (void)brighter:(id)sender { [self nudge:1.5f]; }
- (void)dimmer:(id)sender   { [self nudge:1 / 1.5f]; }
- (void)resetFloor:(id)sender {
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:kLevelKey];
    [self setLevel:kFloor];
}
- (void)turnOff:(id)sender { [self setLevel:0]; }
- (void)restoreAuto:(id)sender {
    for (NSNumber *n in [self keyboards])
        [self.client enableAutoBrightness:YES forKeyboard:n.unsignedLongLongValue];
}

#pragma mark - Open at Login

- (BOOL)opensAtLogin {
    return SMAppService.mainAppService.status == SMAppServiceStatusEnabled;
}

- (void)setOpensAtLogin:(BOOL)on {
    NSError *err = nil;
    SMAppService *svc = SMAppService.mainAppService;
    BOOL ok = on ? [svc registerAndReturnError:&err] : [svc unregisterAndReturnError:&err];
    if (svc.status == SMAppServiceStatusRequiresApproval) {
        [SMAppService openSystemSettingsLoginItems];
    } else if (!ok && err) {
        NSAlert *a = [NSAlert alertWithError:err];
        a.informativeText = @"You can add KeyGlow yourself in System Settings → General → Login Items.";
        [NSApp activateIgnoringOtherApps:YES];
        [a runModal];
    }
}

- (void)toggleLogin:(id)sender { [self setOpensAtLogin:![self opensAtLogin]]; }

#pragma mark - Install

- (BOOL)isInApplications {
    NSString *path = NSBundle.mainBundle.bundlePath;
    for (NSURL *dir in [NSFileManager.defaultManager URLsForDirectory:NSApplicationDirectory
                                                            inDomains:NSLocalDomainMask | NSUserDomainMask])
        if ([path hasPrefix:[dir.path stringByAppendingString:@"/"]]) return YES;
    return NO;
}

// Offers to copy the app into /Applications, then relaunches the copy.
// Returns YES if the app is relaunching and this instance should quit.
- (BOOL)offerMoveToApplications {
    if ([self isInApplications]) return NO;
    [NSApp activateIgnoringOtherApps:YES];
    NSAlert *a = [NSAlert new];
    a.messageText = @"Move KeyGlow to your Applications folder?";
    a.informativeText = @"KeyGlow works best from Applications, and needs to be there to open at login.";
    [a addButtonWithTitle:@"Move to Applications"];
    [a addButtonWithTitle:@"Not Now"];
    if ([a runModal] != NSAlertFirstButtonReturn) return NO;

    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *src = NSBundle.mainBundle.bundlePath;
    NSString *dst = @"/Applications/KeyGlow.app";
    NSError *err = nil;

    // Quit any copy already running from Applications, then replace it.
    for (NSRunningApplication *app in [NSRunningApplication runningApplicationsWithBundleIdentifier:NSBundle.mainBundle.bundleIdentifier])
        if (app.processIdentifier != getpid()) [app terminate];
    if ([fm fileExistsAtPath:dst]) [fm trashItemAtURL:[NSURL fileURLWithPath:dst] resultingItemURL:nil error:nil];
    if (![fm copyItemAtPath:src toPath:dst error:&err]) {
        [[NSAlert alertWithError:err] runModal];
        return NO;
    }
    // Leave the downloaded original behind unless it is on a disk image.
    if (![src hasPrefix:@"/Volumes/"]) [fm trashItemAtURL:[NSURL fileURLWithPath:src] resultingItemURL:nil error:nil];

    NSWorkspaceOpenConfiguration *cfg = [NSWorkspaceOpenConfiguration configuration];
    cfg.createsNewApplicationInstance = YES;
    [NSWorkspace.sharedWorkspace openApplicationAtURL:[NSURL fileURLWithPath:dst] configuration:cfg
                                    completionHandler:^(NSRunningApplication *app, NSError *e) {
        dispatch_async(dispatch_get_main_queue(), ^{ [NSApp terminate:nil]; });
    }];
    return YES;
}

- (void)showWelcome {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    if ([d boolForKey:kWelcomedKey]) return;
    [d setBool:YES forKey:kWelcomedKey];

    [NSApp activateIgnoringOtherApps:YES];
    NSAlert *a = [NSAlert new];
    a.messageText = @"KeyGlow is on";
    a.informativeText = @"Your keyboard backlight is now at its lowest level that still lights the keys. "
                        @"KeyGlow lives in the menu bar, where you can fine-tune the level or turn it off.";
    NSButton *box = [NSButton checkboxWithTitle:@"Open KeyGlow at login" target:nil action:nil];
    box.state = NSControlStateValueOn;
    a.accessoryView = box;
    [a addButtonWithTitle:@"Done"];
    [a runModal];
    if (box.state == NSControlStateValueOn && ![self opensAtLogin]) [self setOpensAtLogin:YES];
}

#pragma mark - Menu

- (NSMenuItem *)add:(NSMenu *)m title:(NSString *)t action:(SEL)a key:(NSString *)k {
    NSMenuItem *i = [m addItemWithTitle:t action:a keyEquivalent:k];
    i.target = self;
    return i;
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    NSArray *kbs = [self keyboards];
    if (kbs.count == 0) {
        self.statusLine.title = @"No backlit keyboard found";
    } else {
        unsigned long long k = [kbs[0] unsignedLongLongValue];
        float b = [self.client brightnessForKeyboard:k];
        NSString *state = b <= 0 ? @"Off"
                        : b <= kFloor * 1.01f ? @"Minimum"
                        : [NSString stringWithFormat:@"%.1f%%", b * 100];
        if ([self.client isAutoBrightnessEnabledForKeyboard:k]) state = @"Automatic (macOS)";
        self.statusLine.title = [@"Backlight: " stringByAppendingString:state];
    }
    self.loginItem.state = [self opensAtLogin] ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)about:(id)sender {
    [NSApp activateIgnoringOtherApps:YES];
    [NSApp orderFrontStandardAboutPanel:sender];
}
- (void)openRepo:(id)sender { [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:kRepoURL]]; }

- (void)buildMenu {
    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    NSImage *img = [NSImage imageWithSystemSymbolName:@"light.min" accessibilityDescription:@"KeyGlow"];
    if (!img) img = [NSImage imageWithSystemSymbolName:@"keyboard" accessibilityDescription:@"KeyGlow"];
    img.template = YES;
    self.item.button.image = img;

    NSMenu *m = [NSMenu new];
    m.delegate = self;
    self.statusLine = [m addItemWithTitle:@"" action:nil keyEquivalent:@""];
    self.statusLine.enabled = NO;
    [m addItem:NSMenuItem.separatorItem];
    [self add:m title:@"Set to Minimum" action:@selector(applyMinimum:) key:@"m"];
    [self add:m title:@"A Little Brighter" action:@selector(brighter:) key:@"="];
    [self add:m title:@"A Little Dimmer" action:@selector(dimmer:) key:@"-"];
    [self add:m title:@"Reset to Lowest Possible" action:@selector(resetFloor:) key:@"0"];
    [m addItem:NSMenuItem.separatorItem];
    [self add:m title:@"Turn Off" action:@selector(turnOff:) key:@""];
    [self add:m title:@"Give Control Back to macOS" action:@selector(restoreAuto:) key:@""];
    [m addItem:NSMenuItem.separatorItem];
    self.loginItem = [self add:m title:@"Open at Login" action:@selector(toggleLogin:) key:@""];
    [self add:m title:@"About KeyGlow" action:@selector(about:) key:@""];
    [self add:m title:@"KeyGlow on GitHub" action:@selector(openRepo:) key:@""];
    [m addItem:NSMenuItem.separatorItem];
    [m addItemWithTitle:@"Quit KeyGlow" action:@selector(terminate:) keyEquivalent:@"q"];
    self.item.menu = m;
}

#pragma mark - Lifecycle

- (void)applicationDidFinishLaunching:(NSNotification *)note {
    if ([self offerMoveToApplications]) return;

    dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_NOW);
    Class cls = NSClassFromString(@"KeyboardBrightnessClient");
    if (!cls) {
        [NSApp activateIgnoringOtherApps:YES];
        NSAlert *a = [NSAlert new];
        a.messageText = @"KeyGlow can't control the keyboard backlight on this Mac.";
        [a runModal];
        [NSApp terminate:nil];
        return;
    }
    self.client = [cls new];
    [self buildMenu];

    // macOS can reset the backlight after sleep or lid close, so reapply then.
    NSNotificationCenter *ws = NSWorkspace.sharedWorkspace.notificationCenter;
    [ws addObserver:self selector:@selector(applyMinimum:) name:NSWorkspaceDidWakeNotification object:nil];
    [ws addObserver:self selector:@selector(applyMinimum:) name:NSWorkspaceScreensDidWakeNotification object:nil];
    [ws addObserver:self selector:@selector(applyMinimum:) name:NSWorkspaceSessionDidBecomeActiveNotification object:nil];

    [self applyMinimum:nil];
    [self showWelcome];
}

// Opening the app again (Finder, Spotlight) while it runs reapplies the minimum.
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)flag {
    [self applyMinimum:nil];
    return NO;
}
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        AppDelegate *d = [AppDelegate new];
        app.delegate = d;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [app run];
    }
    return 0;
}
