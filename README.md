# tailwind_cheat_sheet

A sample Flutter app for tutorial purposes. Let's create a Flutter app that displays a list of Tailwind CSS classes, and shows you the corresponding CSS code when you tap on a class.

## How the Tailwind CSS data works

The app runs Tailwind CSS v4's own compiler, with the default theme, inside the app:

- `js/engine.js` wraps the `tailwindcss` npm package and exposes a small API: the class list, variants, modifiers, and the generated CSS for any class, including variants and arbitrary values such as `md:hover:bg-[#123456]/50`.
- `js/build.js` bundles it with esbuild into `assets/tailwind/engine.js`, the one script the app loads.
- `lib/engine/tailwind.dart` evaluates that bundle with [jsf](https://pub.dev/packages/jsf), which embeds QuickJS on Android, iOS, macOS, Linux and Windows and uses the browser's engine on the web. Tailwind v4 uses BigInt, so the engine needs it: flutter_js doesn't work, because its QuickJS 2021-03-27 builds leave BigInt out.

The bundle is generated, but the Flutter build doesn't run Node, so `assets/tailwind/engine.js` has to be present before `flutter run`.

### Rebuilding the bundle

The Node toolchain is pinned in `mise.toml` and the versions in `package.json` are exact.

```sh
pnpm install
pnpm run build   # writes assets/tailwind/engine.js
pnpm test        # rebuilds, then runs the JS tests in js/
```

To upgrade Tailwind CSS, change the `tailwindcss` version in `package.json`, run `pnpm install` and `pnpm test`, then run the integration tests on a device to check the bundle in QuickJS:

```sh
flutter test integration_test -d macos
```
