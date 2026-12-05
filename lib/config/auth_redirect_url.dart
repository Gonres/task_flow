/// Deep link that Supabase redirects to after the user opens the
/// email confirmation link.
/// Must be listed under Authentication > URL Configuration > Redirect URLs in
/// the Supabase dashboard, and match the scheme registered in
/// AndroidManifest.xml and Info.plist.
const String authRedirectUrl = 'com.example.taskflow://login-callback';
