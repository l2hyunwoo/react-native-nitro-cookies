---
description: "Delete one cookie by name, domain, and path, without removing other cookies that share its name."
---

# Delete one cookie scope

Several cookies can have the same name but a different domain or path. To delete only one of them, call `clearCookie` with the name, domain, and path that the cookie was stored with. [Stores and scope](../concepts/storage#name-domain-and-path) explains domain and path.

## iOS and tvOS: read the cookie first {#apple-retain-the-stored-identity}

```ts
import NitroCookies from "react-native-nitro-cookies";

const url = "https://api.example.com/admin";
const cookies = await NitroCookies.getList(url);
const target = cookies.find(
  (cookie) => cookie.name === "session" && cookie.path === "/admin",
);

if (target?.path) {
  await NitroCookies.clearCookie(url, {
    name: target.name,
    domain: target.domain,
    path: target.path,
  });
}
```

`getList` returns the domain as it is stored, including a dot at the start. Pass it back unchanged.
If the cookie is in the iOS WebKit store, pass `true` to both `getList` and `clearCookie`.
If no cookie matches, `clearCookie` succeeds and changes nothing.

## Android: retain the original write scope

On Android, `getList` cannot return the domain or path. Keep the values that you used to store the cookie:

```ts
const url = "https://api.example.com/admin";
const scope = { name: "session", domain: "api.example.com", path: "/admin" };

await NitroCookies.set(url, {
  ...scope,
  value: "server-issued-token",
  secure: true,
});
await NitroCookies.clearCookie(url, scope);
```

A dot at the start of `domain` makes no difference on Android.

If you called `set` without a `domain`, Android stored the cookie with the host of the URL as its domain. Pass that host as `domain` when you delete it.
A name that starts with `__Host-` is the exception. Store it with an HTTPS URL, `secure: true`, the path `/`, and no `domain`. Leave `domain` out when you delete it too.

Leave `domain` out only for a host-only cookie, which is sent to one host and not to its subdomains. On Android, a `Set-Cookie` header without `Domain` creates one.
Use an HTTPS URL to delete a Secure cookie.

## Completion and validation

| Method            | iOS, tvOS                         | Android                                                             |
| ----------------- | --------------------------------- | ------------------------------------------------------------------- |
| `clearCookie`     | Resolves after the cookie is deleted | Waits for CookieManager, and rejects if it does not accept the change |
| `clearCookieSync` | Returns after the cookie is deleted  | Only requests the deletion and does not wait                        |

Neither method tells you whether the cookie existed.

The name must be valid, the path must start with `/`, and the domain must match the URL. Otherwise, the call fails before it changes any cookie. See [delete cookies](../reference/deletion) and [errors](../reference/errors).

## Log out without clearing unrelated domains

Keep the `name`, `domain`, and `path` of every cookie that the login uses. Cookies with the same name but different paths are separate cookies.
On iOS, also remember which store the login uses.

```ts
import NitroCookies, {
  type CookieIdentifier,
} from "react-native-nitro-cookies";

const url = "https://api.example.com/account";
const identities: CookieIdentifier[] = [
  { name: "session", domain: "api.example.com", path: "/" },
  { name: "session", domain: "api.example.com", path: "/account" },
];

for (const identity of identities) {
  await NitroCookies.clearCookie(url, identity);
}
```

This example deletes only these two cookies from the default store. On iOS and tvOS, use the domains that `getList` returns, because `api.example.com` and `.api.example.com` are different there.
For a login in the iOS WebKit store, pass `true` as the third argument of each `clearCookie` call.
If the cookies belong to unrelated domains, call `clearCookie` with a matching URL for each domain.

`clearAll` deletes every cookie in the store, including those of other sites. Use it only when you want to empty the store.
Deleting the cookies does not end the session on the server, and it does not remove credentials from another store or HTTP client. Log out on the server and clean up those clients too.
