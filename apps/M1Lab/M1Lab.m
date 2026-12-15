/*
 * M1Lab — app de escritorio nativa (AppKit + WKWebView).
 * Compila con clang (NO Swift): evita el bug de CLT/swiftc.
 *
 * clang -fobjc-arc -framework Cocoa -framework WebKit -o M1Lab M1Lab.m
 */
#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

@interface M1App : NSObject <NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate>
@property(strong) NSWindow *window;
@property(strong) WKWebView *webView;
@property(strong) NSTask *server;
@property(copy) NSString *role;
@property(copy) NSString *resourcesPath;
@end

@implementation M1App

- (NSString *)appTitle {
  return [self.role isEqualToString:@"client"] ? @"M1 Control" : @"M1 Server";
}

- (void)log:(NSString *)msg {
  NSString *dir = [NSHomeDirectory() stringByAppendingPathComponent:@".m1lab"];
  [[NSFileManager defaultManager] createDirectoryAtPath:dir
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
  NSString *path = [dir stringByAppendingPathComponent:@"app.log"];
  NSString *line =
      [NSString stringWithFormat:@"%@ %@\n",
                                 [[NSDate date] descriptionWithLocale:nil], msg];
  NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
  if (!fh) {
    [line writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
  } else {
    [fh seekToEndOfFile];
    [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
    [fh closeFile];
  }
  NSLog(@"%@", msg);
}

- (BOOL)startServer {
  NSString *py = [self.resourcesPath stringByAppendingPathComponent:@"m1lab_app.py"];
  if (![[NSFileManager defaultManager] fileExistsAtPath:py]) {
    [self log:[NSString stringWithFormat:@"FATAL: no python en %@", py]];
    return NO;
  }

  NSString *portFile =
      [[NSHomeDirectory() stringByAppendingPathComponent:@".m1lab"]
          stringByAppendingPathComponent:@"port"];
  [[NSFileManager defaultManager] removeItemAtPath:portFile error:nil];

  NSTask *task = [[NSTask alloc] init];
  task.launchPath = @"/usr/bin/python3";
  task.arguments = @[ py, @"--serve-only" ];
  task.currentDirectoryPath = self.resourcesPath;

  NSMutableDictionary *env = [[[NSProcessInfo processInfo] environment] mutableCopy];
  env[@"M1LAB_ROLE"] = self.role ?: @"lab";
  if (!env[@"M1LAB_HOST"]) env[@"M1LAB_HOST"] = @"192.168.0.230";
  if (!env[@"M1LAB_USER"])
    env[@"M1LAB_USER"] = NSUserName() ?: @"urielnakach";
  task.environment = env;

  NSString *logPath =
      [[NSHomeDirectory() stringByAppendingPathComponent:@".m1lab"]
          stringByAppendingPathComponent:@"server.log"];
  [[NSFileManager defaultManager] createFileAtPath:logPath contents:nil attributes:nil];
  NSFileHandle *out = [NSFileHandle fileHandleForWritingAtPath:logPath];
  task.standardOutput = out;
  task.standardError = out;

  @try {
    [task launch];
  } @catch (NSException *ex) {
    [self log:[NSString stringWithFormat:@"No pude arrancar servidor: %@", ex]];
    return NO;
  }
  self.server = task;
  [self log:@"Servidor Python lanzado (--serve-only)"];

  // Esperar puerto (máx ~8s)
  for (int i = 0; i < 80; i++) {
    if ([[NSFileManager defaultManager] fileExistsAtPath:portFile]) {
      NSString *portStr =
          [NSString stringWithContentsOfFile:portFile
                                    encoding:NSUTF8StringEncoding
                                       error:nil];
      portStr = [portStr
          stringByTrimmingCharactersInSet:[NSCharacterSet
                                              whitespaceAndNewlineCharacterSet]];
      if (portStr.length > 0) {
        [self log:[NSString stringWithFormat:@"Puerto listo: %@", portStr]];
        return YES;
      }
    }
    usleep(100000);
  }
  [self log:@"Timeout esperando puerto del servidor"];
  return NO;
}

- (void)stopServer {
  if (self.server && self.server.isRunning) {
    [self.server terminate];
    [self.server waitUntilExit];
  }
  self.server = nil;
}

- (void)buildWindow {
  NSRect frame = NSMakeRect(0, 0, 460, 780);
  NSUInteger style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                     NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable;

  self.window = [[NSWindow alloc] initWithContentRect:frame
                                            styleMask:style
                                              backing:NSBackingStoreBuffered
                                                defer:NO];
  self.window.title = [self appTitle];
  self.window.minSize = NSMakeSize(380, 560);
  [self.window center];
  self.window.releasedWhenClosed = NO;
  self.window.backgroundColor =
      [self.role isEqualToString:@"client"]
          ? [NSColor colorWithCalibratedRed:0.04 green:0.07 blue:0.13 alpha:1]
          : [NSColor colorWithCalibratedRed:0.96 green:0.94 blue:0.92 alpha:1];

  WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
  cfg.preferences.javaScriptCanOpenWindowsAutomatically = YES;

  self.webView = [[WKWebView alloc] initWithFrame:self.window.contentView.bounds
                                    configuration:cfg];
  self.webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  self.webView.navigationDelegate = self;
  self.webView.UIDelegate = self;
  if (@available(macOS 10.15, *)) {
    self.webView.underPageBackgroundColor = self.window.backgroundColor;
  }
  [self.window.contentView addSubview:self.webView];

  NSString *portFile =
      [[NSHomeDirectory() stringByAppendingPathComponent:@".m1lab"]
          stringByAppendingPathComponent:@"port"];
  NSString *portStr =
      [[NSString stringWithContentsOfFile:portFile
                                 encoding:NSUTF8StringEncoding
                                    error:nil]
          stringByTrimmingCharactersInSet:[NSCharacterSet
                                              whitespaceAndNewlineCharacterSet]];
  NSString *urlStr =
      [NSString stringWithFormat:@"http://127.0.0.1:%@/", portStr ?: @"0"];
  NSURL *url = [NSURL URLWithString:urlStr];
  [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
  [self log:[NSString stringWithFormat:@"Cargando UI nativa %@", urlStr]];

  [self.window makeKeyAndOrderFront:nil];
  [NSApp activateIgnoringOtherApps:YES];
}

- (void)loadLaunchEnv {
  // 1) Variables de entorno (si el launcher las exportó)
  NSDictionary *env = [[NSProcessInfo processInfo] environment];
  NSString *role = env[@"M1LAB_ROLE"];
  NSString *host = env[@"M1LAB_HOST"];
  NSString *user = env[@"M1LAB_USER"];

  // 2) Archivo Resources/launch.env (instalador)
  NSString *envPath =
      [self.resourcesPath stringByAppendingPathComponent:@"launch.env"];
  NSString *raw = [NSString stringWithContentsOfFile:envPath
                                            encoding:NSUTF8StringEncoding
                                               error:nil];
  if (raw.length) {
    for (NSString *line in [raw componentsSeparatedByCharactersInSet:
                                    [NSCharacterSet newlineCharacterSet]]) {
      if (![line containsString:@"="]) continue;
      NSArray *parts = [line componentsSeparatedByString:@"="];
      if (parts.count < 2) continue;
      NSString *k = parts[0];
      NSString *v = [[parts subarrayWithRange:NSMakeRange(1, parts.count - 1)]
          componentsJoinedByString:@"="];
      if ([k isEqualToString:@"M1LAB_ROLE"] && !role.length) role = v;
      if ([k isEqualToString:@"M1LAB_HOST"] && !host.length) host = v;
      if ([k isEqualToString:@"M1LAB_USER"] && !user.length) user = v;
    }
  }

  if (!role.length) role = @"lab";
  if (!host.length) host = @"192.168.0.230";
  if (!user.length) user = NSUserName() ?: @"urielnakach";
  self.role = role;

  setenv("M1LAB_ROLE", role.UTF8String, 1);
  setenv("M1LAB_HOST", host.UTF8String, 1);
  setenv("M1LAB_USER", user.UTF8String, 1);

  // Persistir config para el motor Python
  NSString *cfgDir = [NSHomeDirectory() stringByAppendingPathComponent:@".m1lab"];
  [[NSFileManager defaultManager] createDirectoryAtPath:cfgDir
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
  NSString *json = [NSString
      stringWithFormat:
          @"{\"role\":\"%@\",\"active\":0,\"hosts\":[{\"name\":\"lab\",\"host\":"
          @"\"%@\",\"user\":\"%@\"}]}\n",
          role, host, user];
  [json writeToFile:[cfgDir stringByAppendingPathComponent:@"ui.json"]
         atomically:YES
           encoding:NSUTF8StringEncoding
              error:nil];
}

- (void)applicationDidFinishLaunching:(NSNotification *)note {
  NSString *exec = [[NSBundle mainBundle] executablePath];
  self.resourcesPath = [[[NSBundle mainBundle] resourcePath] copy];
  if (!self.resourcesPath) {
    self.resourcesPath =
        [[[exec stringByDeletingLastPathComponent] stringByDeletingLastPathComponent]
            stringByAppendingPathComponent:@"Resources"];
  }
  [self loadLaunchEnv];

  [self log:[NSString stringWithFormat:@"=== %@ desktop start role=%@ ===",
                                       [self appTitle], self.role]];

  if (![self startServer]) {
    NSAlert *a = [[NSAlert alloc] init];
    a.messageText = @"No arrancó el motor de M1Lab";
    a.informativeText = @"Revisa ~/.m1lab/app.log y ~/.m1lab/server.log";
    [a runModal];
    [NSApp terminate:nil];
    return;
  }
  [self buildWindow];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
  return YES;
}

- (void)applicationWillTerminate:(NSNotification *)notification {
  [self stopServer];
}

- (void)webView:(WKWebView *)webView
    didFailProvisionalNavigation:(WKNavigation *)navigation
                       withError:(NSError *)error {
  [self log:[NSString stringWithFormat:@"Nav fail: %@", error]];
}

- (void)webView:(WKWebView *)webView
    decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
                    decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
  NSURL *url = navigationAction.request.URL;
  // Mantener todo en la ventana nativa; no abrir Safari
  if (url && ([url.scheme isEqualToString:@"http"] ||
              [url.scheme isEqualToString:@"https"] ||
              [url.scheme isEqualToString:@"file"])) {
    if ([url.host isEqualToString:@"127.0.0.1"] ||
        [url.host isEqualToString:@"localhost"] || !url.host) {
      decisionHandler(WKNavigationActionPolicyAllow);
      return;
    }
  }
  // Enlaces externos (tailscale.com etc.) sí pueden ir al sistema
  if (url) {
    [[NSWorkspace sharedWorkspace] openURL:url];
  }
  decisionHandler(WKNavigationActionPolicyCancel);
}

@end

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    NSApplication *app = [NSApplication sharedApplication];
    [app setActivationPolicy:NSApplicationActivationPolicyRegular];
    M1App *delegate = [[M1App alloc] init];
    app.delegate = delegate;

    // Menú mínimo nativo
    NSMenu *menubar = [[NSMenu alloc] init];
    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    [menubar addItem:appItem];
    NSMenu *appMenu = [[NSMenu alloc] init];
    NSString *role = [[[NSProcessInfo processInfo] environment] objectForKey:@"M1LAB_ROLE"] ?: @"lab";
    NSString *name = [role isEqualToString:@"client"] ? @"M1 Control" : @"M1 Server";
    [appMenu addItemWithTitle:[NSString stringWithFormat:@"Acerca de %@", name]
                       action:@selector(orderFrontStandardAboutPanel:)
                keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:[NSString stringWithFormat:@"Salir de %@", name]
                       action:@selector(terminate:)
                keyEquivalent:@"q"];
    [appItem setSubmenu:appMenu];
    app.mainMenu = menubar;

    [app run];
  }
  return 0;
}
