using UnityEngine;
using UnityEngine.UI;

public class Boot : MonoBehaviour
{
    void Start()
    {
        var cg = new GameObject("Canvas");
        var cv = cg.AddComponent<Canvas>();
        cv.renderMode = RenderMode.ScreenSpaceOverlay;
        cg.AddComponent<CanvasScaler>();
        var tg = new GameObject("T");
        tg.transform.SetParent(cg.transform, false);
        var t = tg.AddComponent<Text>();
        t.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
        t.fontSize = 60;
        t.alignment = TextAnchor.MiddleCenter;
        t.text = "BOMB SQUAD - build OK";
        t.rectTransform.anchorMin = Vector2.zero;
        t.rectTransform.anchorMax = Vector2.one;
        t.rectTransform.offsetMin = Vector2.zero;
        t.rectTransform.offsetMax = Vector2.zero;
    }
}
