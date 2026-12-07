// The review at a phone's width: a bottom sheet whose body scrolls, with nothing past its edge,
// and while the app's call runs, no way to put it away. Run with doctests/run_view_probe.sh.
import QtQuick
import "../qml" as Kit

Item {
    id: probe
    width: 390
    height: 320

    property int failures: 0

    function check(label, got, want) {
        var ok = JSON.stringify(got) === JSON.stringify(want)
        if (!ok) probe.failures++
        console.log((ok ? "  PASS  " : "  FAIL  ") + label + "   got=" + JSON.stringify(got)
                    + (ok ? "" : "  want=" + JSON.stringify(want)))
    }
    function find(o, name) {
        if (!o) return null
        if (o.objectName === name) return o
        var kids = [].concat(o.data !== undefined ? Array.prototype.slice.call(o.data) : [],
                             o.contentItem ? [o.contentItem] : [])
        for (var i = 0; i < kids.length; ++i) {
            var hit = find(kids[i], name)
            if (hit) return hit
        }
        return null
    }
    // What in the review reaches past its right edge.
    function past(o, edge) {
        var out = []
        function walk(it) {
            if (!it || !it.visible || it.width <= 0) return
            var right = it.mapToItem(review.contentItem, 0, 0).x + it.width
            if (right > edge + 1) out.push((it.objectName || "an item") + " to " + Math.round(right))
            for (var i = 0; i < it.children.length; ++i) walk(it.children[i])
        }
        walk(o)
        return out
    }

    Kit.TxReviewDialog {
        id: review
        prefix: "review"
        rows: [{ label: "You receive", value: "0.333277787035494084 ETH", name: "reviewReceive" },
               { label: "Recipient", value: "0x8626f6940E2eb28930eFb4CeF49B2d1F2C9C1199", mono: true, name: "reviewTo" }]
        quote: ({ ok: true, nonce: 7, gasLimit: 226000, maxFeePerGas: "5000000000", maxPriorityFeePerGas: "2000000000",
                  feeCeilingWeiDisplay: "0.00113", nativeSymbol: "ETH", feeSource: "feeHistory",
                  legs: [{ gasLimit: 46000 }, { gasLimit: 180000 }], replaces: { nonce: 7, raised: true } })
        tier: "normal"
        callList: [{ label: "Approve USDC for Uniswap", to: "0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238" },
                   { label: "Swap USDC for ETH on Uniswap V3", to: "0x3bFA4769FB09eefC5a80d6E87c3B9C650f7Ae48E" }]
        nameOf: function (a) { return a.slice(0, 6) + "…" + a.slice(-4) }
        confirmText: "Confirm swap"
    }

    property int phase: 0
    Timer {
        interval: 400
        repeat: true
        running: true
        onTriggered: {
            probe.phase++
            if (probe.phase === 1) {
                review.open()
            } else if (probe.phase === 2) {
                console.log("")
                console.log("the review on a phone")
                check("is a bottom sheet", review.sheet, true)
                check("its content is the dialog's body, so it scrolls", review.contentItem === review.scrollViewItem, true)
                check("...and here it has to", review.scrollViewItem.contentHeight > review.scrollViewItem.height, true)
                check("nothing passes the sheet's edge", past(review.contentItem, review.contentItem.width), [])
                check("a long value wraps on its row", find(review.contentItem, "reviewTo").width <= review.contentItem.width, true)
                check("idle, it can be dragged down", review.dragToClose, true)
                check("...or backed out of", find(review.contentItem, "reviewCancel").enabled, true)
                review.busy = true
            } else if (probe.phase === 3) {
                console.log("")
                console.log("while the app's call runs, the app decides how it ends")
                check("Back is off", find(review.contentItem, "reviewCancel").enabled, false)
                check("Escape and a press outside don't close it", review.closePolicy, 0)
                check("nor does a drag down", review.dragToClose, false)
                review.busy = false
            } else {
                check("done, it can be put away again", [find(review.contentItem, "reviewCancel").enabled, review.dragToClose], [true, true])
                console.log("")
                console.log("RESULT: " + (probe.failures ? probe.failures + " FAILED" : "ALL PASS"))
                Qt.exit(probe.failures ? 1 : 0)
            }
        }
    }
}
