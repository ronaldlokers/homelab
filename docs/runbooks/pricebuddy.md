# PriceBuddy first rollout

1. After CloudNativePG applies the database, follow [the database runbook](postgres-new-app-database.md#7-revoke-publics-connect) to run
   `REVOKE CONNECT ON DATABASE pricebuddy FROM PUBLIC;` and verify isolation.
2. Wait for Authentik to apply the `pricebuddy-production` blueprint. Add intended users to the `pricebuddy` group in Authentik.
3. The SOPS-encrypted `pricebuddy` Secret holds the bootstrap admin's `APP_USER_EMAIL` and initial `APP_USER_PASSWORD`. Ensure Authentik controls email changes and only issues trusted addresses. Matching emails link existing accounts, including the admin.
4. At https://pricebuddy.lokilabs.net choose Authentik. Verify the bootstrap email opens the existing admin account, a new member gets a User account, repeat logins reuse it and a non-member is denied.

When revoking access, disable the PriceBuddy account as well. Removing group membership alone leaves local password login available.
