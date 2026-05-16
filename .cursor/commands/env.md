# env

Audit environment variables for this project.

Check:
- required variables
- missing variables
- unsafe frontend exposure
- Supabase anon key vs service role key
- OAuth client IDs/secrets
- platform-specific variables
- .env.example consistency

Never print real secrets in the chat.

Return:
- variables required
- where they should live
- whether they are public or private
- setup instructions
