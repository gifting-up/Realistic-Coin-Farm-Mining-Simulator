-- Сигналы и затухание проверяются без доступа к аудиодвижку Roblox.
local Enum={RollOffMode={InverseTapered="InverseTapered"}}
local created=0
local Instance={}
function Instance.new(class)
    if class=="EqualizerSoundEffect" then return {} end
    assert(class=="Sound")
    created+=1
    return {
        IsLoaded=true,plays=0,
        Play=function(self) self.plays+=1; self.running=true end,
        Stop=function(self) self.running=false end,
        Destroy=function(self) self.destroyed=true end,
    }
end
-- RADIO_SOURCE
local radio=Radio.new()
local speaker={}
radio:select(2)
radio:play()
assert(not radio.playing and created==0)
radio:sync(speaker,50,false)
radio:play()
radio:advance(0.01)
local bass=radio.voices[1].sound
assert(#radio.tracks==3 and radio.index==1 and radio.duration==24)
assert(bass.Parent==speaker and bass.Volume>0.23 and bass.RollOffMinDistance>7)
radio:sync(speaker,0,false)
assert(bass.Volume==0)
radio:sync(speaker,100,false)
assert(bass.Volume>0)
radio:select(0)
assert(radio.index==1 and radio.position==0.01)
radio:select(2)
assert(radio.playing and radio.duration==20 and radio.position==0)
radio:advance(0.25)
radio:sync(speaker,100,true)
radio:advance(6)
assert(not bass.running and radio.position==0.25)
radio:sync(speaker,100,false)
radio:advance(20)
assert(radio.index==2 and radio.position==0.25 and bass.running)
radio.loop=false
radio:advance(20.25)
assert(radio.index==3 and radio.playing and radio.duration==30 and radio.position==0.5)
radio:advance(30)
assert(not radio.playing and radio.index==3 and radio.position==0)
radio:select(1)
radio:advance(45)
assert(radio.index==3 and radio.position==1 and radio.playing)
radio:stop()
radio:advance(2)
assert(radio.position==1 and not bass.running)
radio:rewind()
assert(radio.position==0 and not radio.playing)
radio.loop=true
local patterns={}
for i,track in radio.tracks do
    radio:select(i)
    assert(radio.duration*track.bpm==60*32)
    local notes={}
    for step=1,64 do
        radio:advance(if step==1 then 0.001 else radio.duration/64)
        local level=0
        for _,voice in radio.voices do
            local sound=voice.sound
            assert(sound.Volume>=0 and sound.PlaybackSpeed~=0)
            level+=sound.Volume
        end
        assert(level<=0.940001)
        table.insert(notes,tostring(bass.PlaybackSpeed))
    end
    patterns[i]=table.concat(notes,"/")
end
assert(patterns[1]~=patterns[2] and patterns[2]~=patterns[3] and patterns[1]~=patterns[3])
assert(created==7)
radio:sync(nil,50,false)
assert(bass.destroyed and #radio.voices==0 and not radio.playing and radio.position==0)
