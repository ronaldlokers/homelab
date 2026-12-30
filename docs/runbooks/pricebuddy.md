# PriceBuddy first rollout

1. After CloudNativePG applies the database, follow [the database runbook](postgres-new-app-database.md#7-revoke-publics-connect) to run
   `REVOKE CONNECT ON DATABASE pricebuddy FROM PUBLIC;` and verify isolation.
2. Wait for Authentik to apply the `pricebuddy-production` blueprint. Add intended users to the `pricebuddy` group in Authentik.
3. At https://pricebuddy.lokilabs.net choose Authentik. Check that the first login creates a User and the second opens the same account. Verify a non-member is denied.
4. For administration, the local bootstrap account is `admin@pricebuddy.invalid`. Its initial password is in the SOPS-encrypted `pricebuddy` Secret under `APP_USER_PASSWORD`. Existing emails are never linked automatically.

When revoking access, disable the PriceBuddy account as well. Removing group membership alone leaves local password login available.
