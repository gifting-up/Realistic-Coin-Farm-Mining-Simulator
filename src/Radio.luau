-- Игровые аранжировки трёх оригинальных записей CoinFarm из каталога audio.
-- Тон встроенного регулятора громкости служит сэмплом. Один пул на колонку.
local Radio={}
Radio.__index=Radio

-- В каждом такте восемь восьмых. Высота нот и ритм взяты из записей.
local river={
    {41,53,57,60,64,72}, {43,55,58,60,62,65},
    {41,53,57,60,64,72}, {43,55,58,60,62,65},
    {46,53,58,62,65,69}, {46,53,58,62,65,69},
    {41,53,57,60,64,67}, {43,55,58,60,62,65},
}
local tram={
    -- Бас, квинта, четыре голоса клавиш, ответ маримбы.
    {36,43,60,64,67,71,64,60}, {40,35,64,67,71,74,67,64},
    {45,40,69,72,76,79,69,64}, {43,38,67,71,74,76,67,64},
    {41,36,65,69,72,76,69,60}, {40,35,64,67,71,74,67,64},
    {38,33,62,65,69,72,67,64}, {43,38,67,71,74,77,64,67},
}
local rain={
    -- Арпеджио, затем редкие ноты верхнего регистра. Ноль обозначает паузу.
    {50,64,53,60, 0,0, 0,81}, {46,62,53,57,74,0, 0, 0},
    {41,64,57,69, 0,0, 0, 0}, {48,64,55,59,79,0,77, 0},
    {43,62,53,58,82,0,81, 0}, {46,62,53,57,74,0, 0, 0},
    {41,64,57,67, 0,0, 0,74}, {45,61,52,55,74,0,73, 0},
}

local function riverBeat(radio,bar,step)
    local chord=river[bar]
    if step==0 then
        radio:note(1,chord[1],0.46)
        for i=2,5 do radio:note(i,chord[i],0.15) end
    elseif step==2 or step==6 then
        radio:note(6,chord[3],0.105)
    elseif step==4 then
        radio:note(1,chord[1],0.24)
        radio:note(7,chord[6],0.17)
    elseif step==7 and bar%2==0 then
        radio:note(6,chord[5],0.075)
    end
end

local function tramBeat(radio,bar,step)
    local chord=tram[bar]
    if step==0 then
        radio:note(1,chord[1],0.36)
        for i=2,5 do radio:note(i,chord[i+1],0.115) end
    elseif step==2 or step==4 then
        radio:note(1,if step==2 then chord[2] else chord[1],0.3)
    elseif step==6 or step==7 then
        radio:note(step,chord[step+1],0.32)
    else
        radio:note(6,chord[4],0.075)
    end
end

local function rainBeat(radio,bar,step)
    local pitch=rain[bar][step+1]
    if pitch>0 then
        radio:note(step%7+1,pitch,if step==0 then 0.44 elseif step<4 then 0.28 else 0.19)
    end
end

Radio.tracks={
    {name="Riverlight",bpm=80,duration=24,decay=1.75,beat=riverBeat},
    {name="Blue Tram",bpm=96,duration=20,decay=3.1,beat=tramBeat},
    {name="After Rain",bpm=64,duration=30,decay=1.25,beat=rainBeat},
}

function Radio.new()
    return setmetatable({source=nil,volume=50,playing=false,paused=false,
        index=1,duration=Radio.tracks[1].duration,loop=true,position=0,last=-1,
        voices={},elapsed=0,waiting=0,failed=false},Radio)
end

function Radio:silence()
    for _,voice in self.voices do
        voice.sound:Stop()
        voice.gain=0
        voice.pending=false
    end
end

-- Дополнительное усиление и запас по суммарному пику всех семи голосов.
function Radio:mix()
    local total=0
    for _,voice in self.voices do total+=voice.gain end
    local level=self.volume/100*1.72
    if total*level>0.94 then level=0.94/total end
    for _,voice in self.voices do
        local sound=voice.sound
        sound.Volume=voice.gain*level
        if voice.pending then
            sound.TimePosition=0
            sound:Play()
            voice.pending=false
        end
    end
end

function Radio:sync(source,volume,paused)
    if source~=self.source then
        for _,voice in self.voices do voice.sound:Destroy() end
        self.voices={}
        self.source=source
        self.position,self.last,self.playing=0,-1,false
        self.index,self.duration=1,Radio.tracks[1].duration
        self.failed=false
    end
    if self.volume~=volume then
        self.volume=math.clamp(volume,0,100)
        self:mix()
    end
    if paused and not self.paused then self:silence() end
    self.paused=paused
end

function Radio:play()
    if not self.source then return end
    self.waiting,self.failed=0,false
    if #self.voices==0 then
        for n=1,7 do
            local sound=Instance.new("Sound")
            sound.Name="Riverlight"..n
            sound.SoundId="rbxasset://sounds/volume_slider.ogg"
            sound.RollOffMode=Enum.RollOffMode.InverseTapered
            sound.RollOffMinDistance=12
            sound.RollOffMaxDistance=42
            sound.Volume=0
            local eq=Instance.new("EqualizerSoundEffect")
            eq.HighGain=-10
            eq.MidGain=0
            eq.Parent=sound
            sound.Parent=self.source
            self.voices[n]={sound=sound,gain=0,pending=false}
        end
    end
    self.playing=true
end

function Radio:stop()
    self.playing=false
    self:silence()
end

function Radio:rewind()
    self:silence()
    self.position,self.last,self.elapsed=0,-1,0
end

function Radio:select(index)
    local track=Radio.tracks[index]
    if not self.source or not track then return end
    self:rewind()
    self.index,self.duration=index,track.duration
    self:play()
end

function Radio:note(index,pitch,gain)
    local voice=self.voices[index]
    voice.gain=gain
    voice.sound.PlaybackSpeed=2^((pitch-69)/12)
    voice.pending=true
end

function Radio:advance(dt)
    if not self.playing or self.paused then return end
    -- Не отсчитываем трек, пока клиент загружает встроенный звук.
    if not self.voices[1].sound.IsLoaded then
        self.waiting+=dt
        if self.waiting>=6 then
            self.failed=true
            self:stop()
        end
        return
    end
    self.position+=dt
    while self.position>=self.duration do
        if self.loop then
            self.position%=self.duration
            self.last=-1
            break
        end
        if self.index==#Radio.tracks then
            self.playing=false
            self:rewind()
            return
        end
        local remaining=self.position-self.duration
        self:select(self.index+1)
        self.position=remaining
    end
    local track=Radio.tracks[self.index]
    local beat=math.min(63,math.floor(self.position*64/self.duration))
    self.elapsed+=dt
    if self.elapsed<0.035 and self.last==beat then return end
    -- Затухание относится только к прошлым ударам, даже после длинного кадра.
    local decay=math.exp(-track.decay*self.elapsed)
    self.elapsed=0
    for _,voice in self.voices do
        voice.gain*=decay
        if voice.gain<0.001 then voice.gain=0 end
    end
    if self.last~=beat then
        self.last=beat
        track.beat(self,math.floor(beat/8)+1,beat%8)
    end
    self:mix()
end

return Radio
