# supabase

Work on Supabase-related code and configuration.

Focus on:
- database schema
- auth
- RLS policies
- Edge Functions
- storage
- environment variables
- secure client/server separation

Rules:
- never expose service_role keys in frontend
- always consider RLS
- prefer migrations over manual undocumented changes
- explain any SQL before applying it
- keep policies explicit and minimal

After changes:
- summarize security implications
- list dashboard/manual steps
- provide test queries or test cases
