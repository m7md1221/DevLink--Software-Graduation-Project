import 'package:http/http.dart' as http;

/// Mobile mode (P17): the API returns the refresh token in the response body instead of a cookie;
/// [RefreshTokenStore] keeps it in secure storage.
const String apiClientHeader = 'mobile';

http.Client createApiClient() => http.Client();
