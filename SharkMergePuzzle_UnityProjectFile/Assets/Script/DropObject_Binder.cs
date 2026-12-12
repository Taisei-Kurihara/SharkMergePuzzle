using UnityEngine;

public class DropObject_Binder : InspectorSetOnlyBinder
{
    [SerializeField]
    private ObjectName _objectName = ObjectName.HuziKuzira;
    [SerializeField]
    private PolygonCollider2D _polygonCollider;

    protected override void HandOverPresenter()
    {
        try
        {
            if (_polygonCollider == null)
                _polygonCollider = GetComponent<PolygonCollider2D>();
            DropObject_Presenter.Instance.Model_SetUP(_objectName, _polygonCollider);
        }
        catch (System.Exception e)
        {
            Debug.LogError($"DropObject_Binder: PolygonCollider2Dが見つかりません。{e.Message}");
        }

    }
}
