// Sends harry.dance and www.harry.dance to gbfs.harry.dance, keeping the
// path and query string. 302 (temporary) so browsers don't remember it:
// harry.dance may become a homepage later.
var CANONICAL = 'gbfs.harry.dance';

function handler(event) {
  var request = event.request;
  var host = request.headers.host ? request.headers.host.value : '';
  if (host === CANONICAL) {
    return request;
  }

  var parts = [];
  for (var name in request.querystring) {
    var param = request.querystring[name];
    var values = param.multiValue ? param.multiValue : [param];
    for (var i = 0; i < values.length; i++) {
      parts.push(values[i].value === '' ? name : name + '=' + values[i].value);
    }
  }
  var query = parts.length ? '?' + parts.join('&') : '';

  return {
    statusCode: 302,
    statusDescription: 'Found',
    headers: {
      location: { value: 'https://' + CANONICAL + request.uri + query },
      'cache-control': { value: 'no-store' }
    }
  };
}
