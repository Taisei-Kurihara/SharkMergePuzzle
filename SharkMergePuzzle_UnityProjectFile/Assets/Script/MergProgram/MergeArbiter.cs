using System;
using System.Collections.Concurrent;
using UnityEngine;

/// <summary>
/// マージ申請のペアを確認・承認するクラス。
///
/// 役割:
///   両オブジェクトが「互いに相手を対象として」申請した場合にのみ承認する。
///   書類の相互提出を確認するだけの審査係。
///
/// スレッドセーフ設計:
///   Unity の制限は「Unity API（Instantiate/Destroy 等）をメインスレッド以外から呼べない」こと。
///   .NET の ConcurrentDictionary / ConcurrentQueue は Unity 上でも問題なく使用可能。
///   - _pendingPairs: 申請中ペアの管理（TryAdd のアトミック性でペア確認を実現）
///   - _approvedQueue: 承認済みペアのキュー（Update でメインスレッド処理）
///
/// 使い方:
///   各モデルの OnCollisionEnter 等で
///   MergeArbiter.Instance.RequestMerge(自身のGameObject, 相手のGameObject) を呼ぶ。
///   OnMergeApproved イベントにマージ実処理（破壊・生成）を登録する。
/// </summary>
public class MergeArbiter : Singleton<MergeArbiter>
{
    // ---- イベント ----

    /// <summary>
    /// ペアが承認されたときに発火。
    /// 引数: (objectA, objectB)
    /// Destroy / Instantiate 等の Unity API はここに登録したハンドラで実行すること。
    /// </summary>
    public Action<GameObject, GameObject> OnMergeApproved;

    // ---- 内部状態 ----

    /// <summary>
    /// 申請中ペアの管理テーブル。
    /// key   : 正規化ペアキー（順序不問で (A,B)==(B,A) になる）
    /// value : 先に申請した GameObject
    /// </summary>
    private readonly ConcurrentDictionary<long, GameObject> _pendingPairs
        = new ConcurrentDictionary<long, GameObject>();

    /// <summary>
    /// 承認済みマージのキュー。
    /// Unity API はメインスレッドでのみ呼べるため Update() で処理する。
    /// </summary>
    private readonly ConcurrentQueue<(GameObject a, GameObject b)> _approvedQueue
        = new ConcurrentQueue<(GameObject, GameObject)>();

    // ---- 公開メソッド ----

    /// <summary>
    /// マージ申請を受け付ける。
    ///
    /// reporter が target を対象として申請する。
    /// 相手側（target → reporter）の申請がすでに存在する場合はペア成立として承認キューに積む。
    ///
    /// スレッドセーフ:
    ///   ConcurrentDictionary.TryAdd はアトミック操作。
    ///   「キーが存在しなければ追加 → true」「既に存在する → false」が競合なく判定される。
    /// </summary>
    /// <param name="reporter">申請元オブジェクト</param>
    /// <param name="target">衝突対象オブジェクト</param>
    public void RequestMerge(GameObject reporter, GameObject target)
    {
        long key = MakePairKey(reporter.GetInstanceID(), target.GetInstanceID());

        // TryAdd がアトミックに「先着かどうか」を判定する
        if (_pendingPairs.TryAdd(key, reporter))
        {
            // 自分が先着 → 相手の申請を待つ
            return;
        }

        // 相手がすでに申請済み → ペア成立
        if (_pendingPairs.TryRemove(key, out GameObject firstReporter))
        {
            _approvedQueue.Enqueue((firstReporter, reporter));
        }
    }

    // ---- Unity ライフサイクル ----

    private void Update()
    {
        // Unity API（Destroy / Instantiate 等）はメインスレッドでのみ実行可能。
        // キューを Update() で消費することでメインスレッド実行を保証する。
        while (_approvedQueue.TryDequeue(out var pair))
        {
            // どちらかがすでに破壊済みなら処理スキップ
            if (pair.a == null || pair.b == null) continue;

            OnMergeApproved?.Invoke(pair.a, pair.b);
        }
    }

    // ---- ユーティリティ ----

    /// <summary>
    /// 順序に依存しない正規化ペアキーを生成する。
    /// (A,B) と (B,A) が同じ long 値になる。
    /// </summary>
    private static long MakePairKey(int id1, int id2)
    {
        int lo = Math.Min(id1, id2);
        int hi = Math.Max(id1, id2);
        // 上位32bit に hi、下位32bit に lo を詰める
        return ((long)hi << 32) | (uint)lo;
    }
}
