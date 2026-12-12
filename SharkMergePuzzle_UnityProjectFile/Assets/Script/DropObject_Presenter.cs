using UnityEngine;

public class DropObject_Presenter : Singleton<DropObject_Presenter>
{
    public void Model_SetUP(ObjectName name, PolygonCollider2D polygonCollider)
    {
        DropObject_Model model = new DropObject_Model(name, polygonCollider);
    }


}
