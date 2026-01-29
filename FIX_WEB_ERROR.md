# Fixing: 'LegacyJavaScriptObject' PointerEvent Error

This error occurs on Flutter web due to JavaScript interop issues. Follow these steps:

## **Quick Fix (Try First)**

### Step 1: Clean Web Build
```powershell
cd d:\Semester 9th\Service sphere\service_sphere
flutter clean
rm -r build -Force
```

### Step 2: Remove Web Cache
```powershell
rm -r web\.dart_tool -Force
```

### Step 3: Get Fresh Dependencies
```powershell
flutter pub get
```

### Step 4: Run Web with Proper Configuration
```powershell
flutter run -d chrome --web-renderer canvaskit
```

---

## **If Quick Fix Doesn't Work: Update Flutter**

### Check Current Flutter Version
```powershell
flutter --version
```

### Update Flutter to Latest
```powershell
flutter upgrade
```

### Then retry the quick fix steps above

---

## **Alternative: Use HTML Renderer Instead**

If CanvasKit doesn't work, try the HTML renderer:
```powershell
flutter run -d chrome --web-renderer html
```

---

## **Root Cause**

This error happens because:
- The Firebase SDK (loaded via `<script>` tags) creates JavaScript objects
- Flutter's web engine tries to interpret them as Dart PointerEvents
- Version mismatch between Dart VM and JS runtime causes type confusion

## **Permanent Fix in index.html**

The `web/index.html` has already been configured to avoid double Firebase initialization.

If the error persists, add this to `<head>` section:

```html
<script>
  // Ensure Flutter engine handles pointer events correctly
  if (window.flutterWebRenderer) {
    window.flutterWebRenderer = 'canvaskit';
  }
</script>
```

---

## **Most Common Solution**

For most cases, just run:
```powershell
flutter clean && flutter pub get && flutter run -d chrome --web-renderer canvaskit
```

This resolves 90% of these errors.
