# Unity 6.4 to 6.7 — Changes After the 6.3 LTS Pin

**Last verified:** 2026-12-26 (read from Unity's own upgrade guides and "What's new" pages; sources at the end)

The rest of this directory describes Unity 6.3 LTS. This file covers what changed in
the four releases after it (6.4, 6.5, 6.6, 6.7), so an agent working in a newer editor
does not emit APIs that no longer compile. **Read this file when the project's editor is
6000.4 or newer** (`engine.version` in `project.yaml`, or `Installed at pin time` in
`VERSION.md`).

How to read it: **Compile error** means code using the old name stops building.
**Behavior** means it builds but acts differently. Each item names the page it came from.
Items marked **(unverified)** came from a summary, not the page text; check Unity's docs
before relying on them.

Multi-version code can gate on `UNITY_6000_5_OR_NEWER`, `UNITY_6000_6_OR_NEWER` and the
same pattern for other versions.

---

## HIGH RISK — Compile errors

### EntityId replaces InstanceID (6.4 deprecates, 6.5 removes)

- 6.4: `InstanceID` is replaced by the `EntityId` type; the integer methods are marked
  deprecated.
- 6.5: the integer APIs are compile errors: `Object.GetInstanceID`,
  `Resources.InstanceIDToObject`, `Selection.instanceIDs`. Use `go.GetEntityId()`.
- `EntityId` is 8 bytes. Code that stores ids as `int`, casts to or from `int`, parses
  `ToString()` output or sorts by id loses data.

### Removed GameObject and Component shortcuts (6.5)

```csharp
// ❌ Removed
var rb = gameObject.rigidbody;
var r = component.renderer;
gameObject.AddComponent("Rigidbody");

// ✅ Use
var rb = gameObject.GetComponent<Rigidbody>();
var r = GetComponent<Renderer>();
gameObject.AddComponent<Rigidbody>();
```

Also: `GameObject.SampleAnimation(clip, t)` → `AnimationClip.SampleAnimation(go, t)`;
`GameObject.PlayAnimation` / `StopAnimation` → `animation.Play()` / `animation.Stop()`.

### Entities (6.5 and 6.7)

| Removed or obsolete | Use instead | Version |
|---|---|---|
| `Entities.ForEach`, `Job.WithCode`, `IAspect` | `IJobEntity` and `SystemAPI.Query`, `IJob`, `Component` / `EntityQuery` | 6.5 |
| `PlaybackPolicy`; `EntityCommandBuffer` constructors that take it | none; an ECB runs once, so record commands again for each run | 6.7 |
| Managed `SubScene` component on scene entities | `SubSceneReference` component; read its `SubScene` field's `Value` | 6.7 |
| `PostLoadCommandBuffer` | `RequestSceneLoaded.ImportEntity` | 6.7 |
| Write groups (`WriteGroup`, `EntityQueryOptions.FilterWriteGroup`, `TypeManager.GetWriteGroups`) | a tag component excluded with `WithNone<T>` | 6.7 (deprecated) |
| Managed components, `GetComponentObject<T>` | `UnityObjectRef<T>`, `entityManager.GetCompanion<T>(entity)` | 6.6 |

Entities, Collections, Mathematics and Entities Graphics became Core packages in 6.4;
Unity Mathematics is a built-in module in 6.5 and Unity Collections in 6.7 (no package install).
Unity Physics and Unity Serialization are Core packages in 6.5. Character Controller is a
Core package in 6.7.

### Navigation (6.7)

`UnityEngine.Experimental.AI` is obsolete. Namespace is now `Unity.AI.Navigation.LowLevel`.

| Old | New |
|---|---|
| `NavMeshQuery` | `NavWorld` (plus `NavQueryBuffer` only for pathfinding) |
| `NavMeshWorld` | `NavWorld` |
| `NavMeshLocation` | `NavLocation` (`.polygon` → `.node`) |
| `PolygonId` | `NavNode` |
| `PathQueryStatus` | `NavQueryStatus` |
| `NavMeshPolyTypes` | `NavNodeType` (`Ground` → `Polygon`, `OffMeshConnection` → `Link`) |
| `UpdateFindPath` / `GetPathResult` | `ContinueFindPath` / `GetResultFromFindPath` |
| `GetPolygonType` | `GetNodeType` |

Handles from `NavWorld.GetDefaultWorld` must be disposed.

### Netcode (6.7)

- Netcode for Entities 7.0.0 is an independent package again. `World` → `NetcodeWorld`,
  `NetCode` → `Netcode`, timing types move to `Unity.Netcode.NetcodeTime`.
- Netcode for GameObjects 3.0.0 needs Unity 6.7 or later, depends on Netcode for
  Entities, and renames assemblies and types (for example `Unity.Netcode.Editor` →
  `Unity.Netcode.GameObjects.Editor`).

### Audio (6.7) — old APIs, obsolete since before Unity 6, now compile errors

| Old | New |
|---|---|
| `AudioClip.Create(..., bool _3D, bool stream)` and PCM-callback overloads | overloads without `_3D`, plus `AudioSource.spatialBlend` |
| `AudioClip.isReadyToPlay` | `AudioClip.loadState` |
| `AudioSource.GetOutputData(int, int)`, `AudioListener.GetOutputData(int, int)` | `GetOutputData(float[] samples, int channel)` |
| `GetSpectrumData(int, int, FFTWindow)` | `GetSpectrumData(float[] samples, int channel, FFTWindow window)` |
| `AudioSettings.SetDSPBufferSize` | `AudioSettings.GetConfiguration`, change buffers, `AudioSettings.Reset` |
| `ProcessorInstance.CreationParameters` | `GeneratorInstance.CreationParameters` or `RootOutputInstance.CreationParameters` |

`AudioChorusFilter.feedback`, `AudioReverbFilter.roomRolloffFactor` and
`AudioReverbZone.roomRolloffFactor` have no replacement; remove the calls.

### Other compile errors

| Change | Use instead | Version |
|---|---|---|
| `ModelImporter.isFileScaleUsed`, `normalImportMode`, `resampleRotations`, `splitTangentsAcrossSeams`, `tangentImportMode` | `useFileScale`, `importNormals`, `resampleCurves`, `importTangents`; `optimizeMesh` → `optimizeMeshPolygons` / `optimizeMeshVertices` | 6.5 |
| `LowLevelPhysics2D` and namespace `UnityEngine.LowLevelPhysics2D` | `PhysicsCore2D`, namespace `Unity.U2D.Physics` (Unity migrates 6.3 / 6.4 projects) | 6.5 |
| ReplayKit API (iOS), VR Module (XR) | removed with no direct replacement | 6.5 |
| `IVolume` (SRP Core) | `VolumeGizmoDrawer` | 6.4 |
| `UIToolkitInputConfiguration.SetRuntimeInputBackend`, `DefaultEventSystem.LegacyInputProcessor` | remove the calls | 6.6 |
| Legacy UXML `Factory` / `Traits` | `UxmlElement` and `UxmlAttribute` | 6.6 |
| `DebugState`, `DebugState<T>`, `DebugStateAttribute`, legacy `DebugUIDrawer`, `LegacyStyles` (now `[Obsolete(…, true)]`) | implement `ISerializedDebugDisplaySettings`; implement `Create` (returns `VisualElement`) on `DebugUI.Widget` subclasses | 6.6 |
| Playables Delay: `PlayableExtensions.SetDelay/GetDelay/IsDelayed`, `PlayableBehaviour.OnBehaviourDelay`, `FrameData.effectiveParentDelay`, `PlayState.Delayed` | a `PlayableBehaviour` that handles the delay, inserted as parent | 6.7 |
| `Hierarchy` APIs: `HierarchyExtensions.GetEntityId` / `GetNode` and friends, `Hierarchy.RegisterNodeTypeHandler<T>` | `Hierarchy.GetEntityIdFromNode`, `GetNodeFromEntityId`, `GetOrCreateNodeTypeHandler<T>` (full list in the 6.7 guide) | 6.7 |
| `TouchScreenKeyboard.Android.consumesOutsideTouches`, `closeKeyboardOnOutsideTap` | removed; tapping outside no longer dismisses the keyboard | 6.7 |
| Custom 2D sprite shaders calling `SetUpSpriteInstanceProperties()` (removed from URP's `Core2D.hlsl`) | remove the call | 6.7 |

---

## MEDIUM RISK — Behavior changes

| Change | Version |
|---|---|
| **Asset import dependencies:** a dependency reimports dependents only when its *import artifact* changes, not its source. Some `ScriptedImporter` / `AssetPostprocessor` classes stop running. Register with `AssetImportContext.DependsOnSourceAsset` and/or `DependsOnArtifact`. | 6.4 |
| **`Object.Destroy` now calls `OnDisable`** on components of all descendant GameObjects, as `DestroyImmediate` did. Remove manual workarounds or `OnDisable` runs twice. | 6.4 |
| **URP Compatibility Mode removed** (and the `URP_COMPATIBILITY_MODE` define). Custom passes must use Render Graph. | 6.4 |
| **Editor log moves to `<Project>/Logs/Editor.log`.** Scripts outside Unity should pass `-logFile`. `-useGlobalLog` restores the old location. | 6.5 |
| **Android:** minimum API 26, Gradle 9.1.0, AGP 9.0.0, x86-64 removed. | 6.5 |
| **Base Class Library:** Unity supplies `System.Text.Json`, `System.Collections.Immutable`, `System.Reflection.Metadata` and `System.Runtime.CompilerServices.Unsafe`; your own copies are dropped from the build. | 6.5 |
| **Cinemachine is a Core package.** Cinemachine 2 projects auto-upgrade to Cinemachine 3 (different API and data). | 6.6 |
| **`Dictionary<TKey,TValue>` with `[SerializeField]` now serializes.** Existing wrapper types keep working; migrate data by hand. | 6.6 |
| **YAML:** word wrapping disabled, "Reduce Version Control Noise" removed. Expect unrelated YAML diffs; reserialize with `AssetDatabase.ForceReserializeAssets`. | 6.6 |
| **`UNITY_64` and `DEVELOPMENT_BUILD` defines deprecated** (analyzer warnings UAC0008 / UAC0009; errors under warnings-as-errors; removed in 6.8). Use `IntPtr.Size`, `UNITY_ENABLE_CHECKS`, `UNITY_INCLUDE_INSTRUMENTATION` or `Debug.isDebugBuild`. `BuildOptions.ForceEnableAssertions` → `PlayerSettings.SetManagedCodeVariant(target, ManagedCodeVariant.Checked)`. | 6.6 |
| **Dynamic batching is obsolete.** | 6.6 |
| **Meshes used by Particle System Shape, Terrain Detail Mesh or Mesh Collider must have Read/Write enabled**, or the build fails. | 6.6 |
| **Android:** minimum GLES 3.1 (ES 3.0-only devices without Vulkan can no longer run the app); `PlayerSettings.openGLRequireES31` is a no-op. | 6.6 |
| **Android Compile API Level** is separate from Target API Level (`PlayerSettings.Android.compileSdkVersion`). | 6.7 |
| **Windows players link the VC++ runtime dynamically.** Unity copies `vcruntime140.dll`, `vcruntime140_1.dll`, `msvcp140.dll` next to `UnityPlayer.dll` (`PlayerSettings.Windows.copyVCRuntime`, on by default). Custom installers can fail with a missing `VCRUNTIME140.dll`. | 6.7 |
| **iOS / iPadOS / tvOS minimum version is 16.0.** | 6.7 |
| **UI Toolkit theme (TSS) selectors override built-in styles regardless of specificity.** Opt out with the "Legacy theme priority" project setting. | 6.7 |
| **Static Batching is off by default in new URP and HDRP projects** (upgraded projects keep their setting). | 6.7 |
| **Diagnostic data is configured per build profile** (`EngineDiagnosticsSettings.enabled`); Unity Cloud-linked projects collect by default. | 6.7 |
| **Package Manager policy:** `ProjectSettings/PackageManager.policy` is created on first open in 6.7. Commit it. Default policy allows only trusted packages. | 6.7 |
| **Input System is a Core package** in 6.7 with a version matching the editor; use 1.x for 6.6 and earlier. | 6.7 |

---

## LOW RISK — Deprecations that still work

| Deprecated | Replacement | Version |
|---|---|---|
| PVRTC texture compression (import) | ASTC or ETC | 6.4 |
| HoloLens 2 plug-in | OpenXR (`com.unity.xr.openxr`) | 6.4 |
| Built-In Render Pipeline | URP (supported through the full 6.7 lifecycle per Unity) | 6.5 |
| Progressive CPU Lightmapper | Unity Compute Light Baker or Progressive GPU | 6.6 |
| OptiX denoiser (removed in 6.7) | OIDN | 6.5 |
| Entities Journaling; Entities Hierarchy window | standard Hierarchy window | 6.5 / 6.6 |
| `PlayerSettings.gpuSkinning` | `PlayerSettings.meshDeformation` (`CPU` or `GPUBatched`) | 6.7 |
| Enlighten Realtime GI | Surface Cache GI (URP) | 6.7 |
| Baked occlusion culling (hidden in new projects) | none listed | 6.7 |
| Oculus XR Plugin | Unity OpenXR: Meta (`com.unity.xr.meta-openxr`) | 6.7 |
| `Input.location`, `Input.compass`, `Input.deviceOrientation` | Input System `LocationSensor`, `CompassSensor`, `DeviceOrientationSensor` | 6.7 |
| `com.unity.jobsprofiler` | Profiler CPU Usage "New Timeline (Experimental)" | 6.7 |
| Multiplayer Play Mode window | Play Mode Scenario (removal planned in 7.1 per release notes) | 6.7 |

---

## Version-by-version headlines

| Version | Release | What to know when writing code |
|---|---|---|
| 6.4 | Mar 2026 | Project Auditor in the editor, ECS packages become Core, URP Compatibility Mode removed, asset import dependency rules change. |
| 6.5 | Jun 2026 | `EntityId` replaces integer ids, GameObject shortcuts removed, Physics Core 2D rename, Android minimums raised, Editor log in the project. |
| 6.6 | Sep 2026 | Cinemachine 3 core, `UNITY_64` / `DEVELOPMENT_BUILD` deprecated, Dictionary serialization, Content Directories (new build system; Addressables 4.0 adds a schema for it). |
| 6.7 | Dec 2026 (6000.7.0f1, Dec 9, 2026) | Navigation rewrite (`NavWorld`), Netcode 7 / NGO 3, obsolete audio APIs removed, Surface Cache GI and new URP features, 2D Physics Core components. |

### New in 6.7 worth knowing (not breaking)

- **2D Physics Core components** (Add Component → Physics 2D (Core)): Physics Pose, Physics Area (Circle, Capsule), Physics Constraint (Hinge, Distance). They cover Rigidbody 2D and Collider 2D features but work differently, so do not assume one-to-one migration. New package `com.unity.2d.physics`.
- **URP:** Ground Truth Ambient Occlusion is the default; AgX tone mapping; Screen Space Reflection renderer feature; upscaler priority list (FSR3/FSR4, DLSS 4.5, MetalFX); Deferred and Deferred+ in Tile-Only Mode.
- **Audio:** scriptable audio effects, seekable generators, 7.1.4 layouts.
- **Unity CLI:** `unity` commands, including render graph commands (needs the Unity Pipeline package).

### 6.5 notes: Physics Core 2D features

Up to 1024 physics worlds (was 128), `Light2DProvider` and `ShadowShape2DProvider` for custom
2D lights and shadows, `Graphics.RenderSprite` / `RenderSpriteInstanced`, and a Physics Core
2D profiler module.

---

## Unverified claims (check before use)

- 6.6: new projects default Enter Play Mode to "Reload Scene only"; `[AutoStaticsCleanup]` /
  `[NoAutoStaticsCleanup]` attributes. Seen only in a summary of the 6.6 page.
- 6.6: WebGPU leaves experimental status. Seen only in a summary.
- 6.6 package numbers (Shader Graph 17.6, VFX Graph 17.6, Input System 1.20): summary only.
- Parts of the 6.7 "What's new" page and release notes were not read in full.

---

## Sources

- 6.4: https://docs.unity.com/en-us/engine/6000.7/manual/upgrade-guides/upgrade-guide-unity64 and https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity64
- 6.5: https://docs.unity.com/en-us/engine/6000.5/manual/upgrade-guides/upgrade-guide-unity65 and https://docs.unity.com/en-us/engine/6000.5/manual/whats-new/unity65
- 6.6: https://docs.unity.com/en-us/engine/6000.6/manual/upgrade-guides/upgrade-guide-unity66 and https://docs.unity.com/en-us/engine/6000.6/manual/whats-new/unity66
- 6.7: https://docs.unity.com/en-us/engine/6000.7/manual/upgrade-guides/upgrade-guide-unity67 and https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity67
- 6.7 release notes: https://unity.com/releases/editor/whats-new/6000.7.0
- Support policy: https://unity.com/releases/unity-6/support
