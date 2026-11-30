"""Check install package structure before handing it to SideStore."""
import pathlib, plistlib, sys
app = pathlib.Path(sys.argv[1])
extension = app / 'PlugIns/DaymarkWidget.appex'
for bundle in [app, extension]:
    info = plistlib.loads((bundle / 'Info.plist').read_bytes())
    assert (bundle / info['CFBundleExecutable']).is_file(), 'Missing executable'
    assert info['MinimumOSVersion'].split('.')[0] == '26', 'Unexpected deployment target'
app_info = plistlib.loads((app / 'Info.plist').read_bytes())
ext_info = plistlib.loads((extension / 'Info.plist').read_bytes())
assert ext_info['CFBundleIdentifier'].startswith(app_info['CFBundleIdentifier'] + '.')
assert ext_info['NSExtension']['NSExtensionPointIdentifier'] == 'com.apple.widgetkit-extension'
for name in ['app', 'widget']:
    entitlements = plistlib.loads(pathlib.Path('build/' + name + '-entitlements.plist').read_bytes())
    assert entitlements['com.apple.security.application-groups'] == ['group.app.daymark.shared']
print('App, WidgetKit extension, iOS floor and embedded App Group entitlements verified.')
