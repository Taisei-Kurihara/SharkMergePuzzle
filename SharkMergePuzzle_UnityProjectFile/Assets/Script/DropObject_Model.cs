using UniRx;
using UniRx.Triggers;
using UnityEngine;
using UnityEngine.Rendering;

public enum ObjectName
{
    HuziKuzira  = 0,  // フジクジラ
    NekoZame    = 1,  // ネコザメ
    NemuriBuka  = 2,  // ネムリブカ
    Tumaguro    = 3,  // ツマグロ
    Rabuka      = 4,  // ラブカ
    TyouZame    = 5,  // チョウザメ
    ShumokuZame = 6,  // シュモクザメ
    Megamouth   = 7,  // メガマウス
    Helicoprion = 8,  // ヘリコプリオン
    ZinBeiZame  = 9,  // ジンベイザメ
    Megalodon   = 10, // メガロドン
}
public class DropObject_Model
{
    readonly private ObjectName _thisName;
    readonly private PolygonCollider2D _thisPolygonCollider;

    readonly private GameObject _thisGameObject;

    public DropObject_Model(ObjectName name, PolygonCollider2D meshCollider)
    {
        this._thisName = name;
        this._thisPolygonCollider = meshCollider;
        this._thisGameObject = meshCollider.GetComponent<GameObject>();

        InitColliderSettings();
    }

    private void InitColliderSettings()
    {
        _thisPolygonCollider.OnCollisionEnter2DAsObservable()
            .Subscribe(collision =>
            {
                Debug.Log($"衝突したオブジェクト: {collision.gameObject.name}");
            })
            .AddTo(_thisPolygonCollider);
    }

    /// <summary>
    /// poolに戻される前に行う処理を記述
    /// </summary>
    public void ReturnPool()
    {

    }
}
