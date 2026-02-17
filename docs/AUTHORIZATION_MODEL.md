# Authorization Model

This project enforces an `owner-only + public shares` model for user data:

- Authenticated routes must use `JwtAuthGuard`.
- User-scoped resources are always queried/mutated with the current `userId`.
- Storage filesystem paths are internally scoped by user (`<userId>/...`) to prevent cross-user access.
- Public sharing is explicit and token-based through the shares module.
- Admin ACL rules remain available for admin-managed capabilities, but business data access stays owner-scoped by default.

This keeps authorization behavior predictable while remaining compatible with existing public share flows.
