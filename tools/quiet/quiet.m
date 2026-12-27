// Loaded only into the private test copy of Godot: it never activates, never shows a window, never takes the mouse.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
static BOOL (*policy)(id, SEL, NSApplicationActivationPolicy);
static BOOL q_policy(id s, SEL c, NSApplicationActivationPolicy p) { return policy(s, c, NSApplicationActivationPolicyProhibited); }
static void q_bool(id s, SEL c, BOOL b) {}
static void q_void(id s, SEL c) {}
static void q_obj(id s, SEL c, id o) {}
static void put(Class k, SEL s, IMP i) { Method m = class_getInstanceMethod(k, s); if (m) class_replaceMethod(k, s, i, method_getTypeEncoding(m)); }
__attribute__((constructor)) static void quiet(void) {
	Class a = [NSApplication class], w = [NSWindow class];
	policy = (void *)method_getImplementation(class_getInstanceMethod(a, @selector(setActivationPolicy:)));
	put(a, @selector(setActivationPolicy:), (IMP)q_policy);
	put(a, @selector(activateIgnoringOtherApps:), (IMP)q_bool);
	put(a, NSSelectorFromString(@"activate"), (IMP)q_void);
	put(w, @selector(makeKeyAndOrderFront:), (IMP)q_obj);
	put(w, @selector(orderFront:), (IMP)q_obj);
	put(w, @selector(orderFrontRegardless), (IMP)q_void);
	put(w, @selector(makeKeyWindow), (IMP)q_void);
}
