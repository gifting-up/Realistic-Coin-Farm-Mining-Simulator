-- Сигналы и затухание проверяются без доступа к аудиодвижку Roblox.
local Enum={RollOffMode={LinearSquare="LinearSquare"}}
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
assert(#radio.tracks==9 and radio.shuffle and not radio.loop and radio.index==1 and radio.duration==24)
assert(bass.Parent==speaker and bass.Volume>0.23 and bass.RollOffMinDistance==3 and bass.RollOffMaxDistance==54 and bass.RollOffMode=="LinearSquare")
radio:sync(speaker,0,false)
assert(bass.Volume==0)
radio:sync(speaker,100,false)
assert(bass.Volume>0)
radio:select(0)
assert(radio.index==1 and radio.position==0.01)
radio:mode(false,false)
radio:select(2)
assert(radio.playing and radio.duration==20 and radio.position==0)
radio:advance(0.25)
radio:sync(speaker,100,true)
radio:advance(6)
assert(not bass.running and radio.position==0.25)
radio:sync(speaker,100,false)
radio.loop=true
radio:advance(20)
assert(radio.index==2 and radio.position==0.25 and bass.running)
radio.loop=false
radio:advance(18.95)
assert(radio.index==2 and math.abs(radio.blend-0.5)<1e-5)
local a,b=0,0
for i=1,7 do a+=radio.voices[i].sound.Volume; b+=radio.voices[i+7].sound.Volume end
assert(a>0 and b>0 and a+b<=0.940001)
radio:advance(1.3)
assert(radio.index==3 and radio.playing and math.abs(radio.position-2.1)<0.001)
radio:select(9)
radio:advance(radio.duration+0.1)
assert(radio.index==1 and radio.playing and math.abs(radio.position-1.7)<0.001)
radio:select(1)
radio:advance(45)
assert(radio.index==3 and math.abs(radio.position-4.2)<0.001 and radio.playing)
radio:stop()
radio:advance(2)
assert(math.abs(radio.position-4.2)<0.001 and not bass.running)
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
assert(created==14)
radio:mode(true,false)
radio:select(1)
local heard={[1]=true}
for _=2,9 do
    local expected=radio:upcoming()
    radio:advance(radio.duration-radio.position-0.7)
    assert(radio:upcoming()==expected)
    radio:advance(0.75)
    assert(radio.index==expected and not heard[expected])
    heard[expected]=true
end
radio:seek(11)
assert(radio.position==11 and radio.blend==0 and radio.playing)
radio:seek(-10)
assert(radio.position==0)
radio:stop()
radio:seek(100)
assert(radio.position<radio.duration and not radio.playing)
radio:sync(nil,50,false)
assert(bass.destroyed and #radio.voices==0 and not radio.playing and radio.position==0)
