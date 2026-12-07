-- Trusted authoring example. Export with Project.encode; load saved bytes with Project.decode.
return {
  version=1,id="demo-project",title="Lua-Flash project example",
  entry={kind="scene",id="garden"},
  assets={
    hero={kind="atlas",path="assets/hero.png",frameWidth=16,frameHeight=16},
    tiles={kind="atlas",path="assets/tiles.png",frameWidth=16,frameHeight=16},
    theme={kind="audio",path="assets/theme.ogg"}
  },
  animations={walk={asset="hero",initial="walk",clips={walk={fps=8,frames={1,2,3,4}}}}},
  scenes={garden={objects={
    {id="root",transform={x=20,y=30}},
    {id="hero",parent="root",sprite={asset="hero",animation="walk"}}
  }}},
  maps={garden={width=8,height=4,size=16,atlas="tiles",layers={
    {name="ground",solid=true,tiles={{1,4,1},{2,4,1},{3,4,1}}}
  }}}
}
