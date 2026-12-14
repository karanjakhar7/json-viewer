#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

// Headless component tests for the local docs/index.html resource.
static NSString *testFile;
static WKWebView *view;
static NSString *componentFile;
static NSString *fragment;
static CGFloat width, height;

static BOOL openReceived, copyReceived;
@interface Test : NSObject<WKNavigationDelegate, WKScriptMessageHandler>
@end
@implementation Test
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message {
  if (!message.frameInfo.isMainFrame || message.webView != view || ![view.URL.absoluteURL isEqual:[NSURL fileURLWithPath:componentFile].absoluteURL]) {
    NSLog(@"Unexpected origin. frame=%d same=%d page=%@ expected=%@ request=%@",message.frameInfo.isMainFrame,message.webView==view,view.URL,[NSURL fileURLWithPath:componentFile],message.frameInfo.request.URL); exit(1);
  }
  if ([message.name isEqual:@"openDocument"] && [message.body isEqual:@"open"]) openReceived=YES;
  if ([message.name isEqual:@"copyText"] && [message.body isEqual:@"$.orders[0].status"]) copyReceived=YES;
}
- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
  NSLog(@"failed loading resource: %@",error); exit(2);
}
- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
  NSError *err = nil;
  NSString *suite = [NSString stringWithContentsOfFile:testFile encoding:NSUTF8StringEncoding error:&err];
  if (!suite) { NSLog(@"Failed to read tests: %@",err); exit(2); }
  [webView callAsyncJavaScript:suite arguments:@{} inFrame:nil inContentWorld:WKContentWorld.pageWorld completionHandler:^(id result, NSError *error) {
    if (error) { NSLog(@"Tests failed: %@",error); exit(1); }
    if (!copyReceived || !openReceived) { NSLog(@"Missing clipboard or file message"); exit(1); }
    NSLog(@"Test results: %@. Native messages passed.",result); exit(0);
  }];
}
@end

int main(int argc,const char *argv[]) {
 @autoreleasepool {
  if (argc < 3) return 2;
  [NSApplication sharedApplication];
  width=argc>3?atof(argv[3]):460;
  height=argc>4?atof(argv[4]):550;
  componentFile = [NSString stringWithUTF8String:argv[1]];
  testFile = [NSString stringWithUTF8String:argv[2]];
  NSURL *url = [NSURL fileURLWithPath:componentFile];
  fragment = @"";
  NSURL *testUrl = [NSURL URLWithString:[url.absoluteString stringByAppendingString:fragment]];
  static Test *test;
  test = [Test new];
  WKWebViewConfiguration *config = [WKWebViewConfiguration new];
  config.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
  [config.userContentController addScriptMessageHandler:test name:@"openDocument"];
  [config.userContentController addScriptMessageHandler:test name:@"copyText"];
  view = [[WKWebView alloc] initWithFrame:NSMakeRect(0,0,width,height) configuration:config];
  view.navigationDelegate=test;
  [view loadFileURL:testUrl allowingReadAccessToURL:url.URLByDeletingLastPathComponent];
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW,30*NSEC_PER_SEC), dispatch_get_main_queue(), ^{ NSLog(@"Component test timeout"); exit(3); });
  [[NSRunLoop currentRunLoop] run];
  (void)test;
 }
 return 0;
}
