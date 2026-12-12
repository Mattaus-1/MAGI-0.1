.pragma library

// Generate a deterministic branching circuit tree once, then let infection
// propagate along its wires before filling neighboring components.
function build(restoring) {
    var shapes=[[[395,0],[745,0],[745,210],[635,275],[505,275],[395,210]],
                [[30,190],[285,190],[420,310],[420,425],[30,425]],
                [[855,190],[1110,190],[1110,425],[720,425],[720,310]]]
    var columns=72, rows=28, size=columns*rows, maps=[]
    function inside(x,y,points) {
        var result=false
        for(var i=0,j=points.length-1;i<points.length;j=i++) {
            var a=points[i],b=points[j]
            if((a[1]>y)!==(b[1]>y) && x<(b[0]-a[0])*(y-a[1])/(b[1]-a[1])+a[0])result=!result
        }
        return result
    }
    function noise(a,b,p) {
        var n=Math.sin(a*127.1+b*311.7+p*73.13)*43758.5453
        return n-Math.floor(n)
    }
    for(var panel=0;panel<3;panel++) {
        var valid=[],wire=[],dist=[],arrival=[]
        var minCol=columns,maxCol=0,minRow=rows,maxRow=0
        for(var row=0;row<rows;row++)for(var col=0;col<columns;col++) {
            var id=row*columns+col
            valid[id]=inside(col*16+8,row*16+8,shapes[panel])
            wire[id]=false;dist[id]=1e9;arrival[id]=1.01
            if(valid[id]) {minCol=Math.min(minCol,col);maxCol=Math.max(maxCol,col);minRow=Math.min(minRow,row);maxRow=Math.max(maxRow,row)}
        }
        function mark(c,r) {if(c>=0 && c<columns && r>=0 && r<rows)wire[r*columns+c]=true}
        var trunk=Math.round((minRow+maxRow)/2), seedRow=trunk
        while(!valid[seedRow*columns+maxCol] && seedRow<maxRow)seedRow++
        trunk=seedRow
        for(var c=maxCol;c>=minCol;c--) {
            if((maxCol-c)%4===3) {
                var next=Math.max(minRow+1,Math.min(maxRow-1,trunk+(noise(c,0,panel)>.5?1:-1)*(2+Math.floor(noise(c,1,panel)*3))))
                for(var r=Math.min(trunk,next);r<=Math.max(trunk,next);r++)mark(c,r)
                trunk=next
            }
            mark(c,trunk)
            if((maxCol-c)%5===2) {
                var sign=noise(c,2,panel)>.5?1:-1
                var tip=Math.max(minRow,Math.min(maxRow,trunk+sign*(3+Math.floor(noise(c,3,panel)*6))))
                for(var arm=Math.min(trunk,tip);arm<=Math.max(trunk,tip);arm++)mark(c,arm)
                var length=3+Math.floor(noise(c,4,panel)*6)
                for(var k=1;k<=length;k++)mark(c-k,tip)
                var fork=c-Math.floor(length*.6)
                for(var f=1;f<=3;f++)mark(fork,tip-sign*f)
            }
        }
        // A binary heap keeps the one-time shortest-path calculation inexpensive.
        var heap=[]
        function push(id,cost) {
            var n=heap.length;heap.push([id,cost])
            while(n>0) {var parent=(n-1)>>1;if(heap[parent][1]<=cost)break;heap[n]=heap[parent];n=parent}
            heap[n]=[id,cost]
        }
        function pop() {
            var result=heap[0],last=heap.pop()
            if(heap.length) {
                var n=0
                while(n*2+1<heap.length) {
                    var child=n*2+1
                    if(child+1<heap.length && heap[child+1][1]<heap[child][1])child++
                    if(heap[child][1]>=last[1])break
                    heap[n]=heap[child];n=child
                }
                heap[n]=last
            }
            return result
        }
        var source=seedRow*columns+maxCol
        if(restoring) {
            var target=[[570,275],[56,392],[720,350]][panel],nearest=1e9
            for(var candidateId=0;candidateId<size;candidateId++)if(valid[candidateId]) {
                var dx=candidateId%columns*16+8-target[0]
                var dy=Math.floor(candidateId/columns)*16+8-target[1]
                if(Math.abs(dx)+Math.abs(dy)<nearest) {nearest=Math.abs(dx)+Math.abs(dy);source=candidateId}
            }
        }
        dist[source]=0;push(source,0)
        while(heap.length) {
            var current=pop(),at=current[0]
            if(current[1]>dist[at])continue
            var x=at%columns,y=Math.floor(at/columns)
            var neighbors=[at-1,at+1,at-columns,at+columns]
            for(var ni=0;ni<4;ni++) {
                var neighbor=neighbors[ni]
                if(neighbor<0 || neighbor>=size || !valid[neighbor])continue
                if(ni<2 && Math.abs(neighbor%columns-x)!==1)continue
                var cost=wire[neighbor]?1.0:8.0+noise(neighbor%columns,Math.floor(neighbor/columns),panel)*3
                var candidate=dist[at]+cost
                if(candidate<dist[neighbor]) {dist[neighbor]=candidate;push(neighbor,candidate)}
            }
        }
        var maximum=0
        for(var id=0;id<size;id++)if(valid[id] && dist[id]<1e9)maximum=Math.max(maximum,dist[id])
        var start=restoring?0:[.12,.40,0][panel],end=restoring?1:[.93,1,.79][panel]
        for(var id=0;id<size;id++)if(valid[id])arrival[id]=start+(end-start)*dist[id]/maximum
        maps.push(arrival)
    }
    if(restoring) {
        // CASPER's surviving cell is the only origin. Other cores activate only
        // after the blue wave reaches CASPER's connector and crosses the MAGI bus.
        var exit=maps[1][21*columns+25]*.58+.045
        var starts=[exit+.035,0,exit+.07],ends=[.92,.58,.95]
        for(var panel=0;panel<3;panel++)for(var id=0;id<size;id++) {
            if(maps[panel][id]<=1)maps[panel][id]=starts[panel]+(ends[panel]-starts[panel])*maps[panel][id]
        }
    }
    return maps
}
