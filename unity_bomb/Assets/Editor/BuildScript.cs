using UnityEditor;
using UnityEditor.Build;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class BuildScript
{
    public static void Build()
    {
        var scene = EditorSceneManager.NewScene(NewSceneSetup.DefaultGameObjects, NewSceneMode.Single);
        new GameObject("Boot").AddComponent<Boot>();
        EditorSceneManager.SaveScene(scene, "Assets/Main.unity");
        PlayerSettings.productName = "Bomb Squad";
        PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Android, "com.duroob.bomb");
        PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android, ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel24;
        EditorUserBuildSettings.buildAppBundle = false;
        var opts = new BuildPlayerOptions
        {
            scenes = new[] { "Assets/Main.unity" },
            locationPathName = "build/bomb.apk",
            target = BuildTarget.Android,
            options = BuildOptions.None
        };
        var r = BuildPipeline.BuildPlayer(opts);
        if (r.summary.result != UnityEditor.Build.Reporting.BuildResult.Succeeded)
            EditorApplication.Exit(1);
    }
}
