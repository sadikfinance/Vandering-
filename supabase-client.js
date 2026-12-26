/* Public browser configuration only. Never put a Supabase secret key here. */
(() => {
  const SUPABASE_URL = "https://oranbdabnfnphjmuizew.supabase.co";
  const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_RFId9fDD7A545LyKDpdYjQ_BA2ChXJ-";
  if (!window.supabase?.createClient) {
    console.error("Supabase JS library did not load.");
    return;
  }
  window.vandSupabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
    auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
  });
})();