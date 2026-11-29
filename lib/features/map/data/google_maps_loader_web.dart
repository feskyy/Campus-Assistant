import 'dart:js_interop';

@JS('loadCampusGoogleMaps')
external JSPromise<JSBoolean> _loadCampusGoogleMaps(JSString key);

Future<bool> loadBrowserGoogleMaps(String key) async =>
    (await _loadCampusGoogleMaps(key.toJS).toDart).toDart;
