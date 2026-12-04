# Rewardrail Offerwall example

One screen: a user id, "Open offerwall", and every callback written below it.

```
cp rewardrail.local.example.json rewardrail.local.json   # fill in endpoint, placement key, secret (never committed)
flutter run --dart-define-from-file=rewardrail.local.json
```

The example signs the user in the app **only because it is a demo**. A real app gets the signature from its own
server; the app secret must never be inside an app.
