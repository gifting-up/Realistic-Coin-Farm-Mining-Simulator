-- Игровые аранжировки CoinFarm. Первые три записи также доступны в audio.
-- Тон встроенного регулятора громкости служит сэмплом. Два банка по семь голосов для переходов.
local Radio={}
Radio.__index=Radio

-- В каждом такте восемь восьмых.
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

-- Три оригинальные миниатюры. Низкий пульс, синкопы и разные ответы солиста.
local harbor={
    {38,53,57,60,65,69},{41,53,60,64,69,72},{43,55,58,62,70,65},{46,57,62,65,69,62},
    {41,55,60,64,67,72},{45,55,60,64,76,72},{43,53,58,62,70,67},{45,55,61,64,69,64},
}
local lanterns={
    {39,55,58,62,74,67},{43,53,58,65,77,74},{46,53,60,65,72,65},{41,56,60,63,68,72},
    {44,55,60,63,75,72},{48,55,58,63,70,67},{41,56,60,63,72,68},{46,53,56,62,74,70},
}
local summit={
    {40,55,59,62,71,74},{42,54,57,64,73,69},{43,54,59,62,78,74},{47,54,57,62,71,66},
    {48,55,59,64,76,79},{43,55,59,62,74,71},{45,55,60,64,72,67},{47,54,57,63,75,71},
}
local function phrase(score,pattern)
    return function(player,bar,step)
        local chord=score[bar]
        if step==0 then
            player:note(1,chord[1],0.35)
            for i=2,4 do player:note(i,chord[i],0.117) end
        elseif step==4 then player:note(1,chord[1]+(if bar%2==0 then 7 else 12),0.19) end
        local n=pattern[step+1]
        if n>0 then
            local pitch=chord[n]
            if bar==8 and step>=6 then pitch=chord[1]+24 end
            player:note(5+step%3,pitch,if n>=5 then 0.225 else 0.09)
        end
    end
end

-- Новые восьмитактовые темы для набережной, центра и ночной линии.
local pier={
    {37,56,59,64,68,71},{42,54,57,61,69,64},{47,54,59,62,66,73},{40,55,59,66,71,67},
    {45,55,59,64,76,71},{44,56,59,63,75,68},{42,57,61,64,69,73},{44,54,60,63,68,66},
}
local arcade={
    {43,55,60,64,72,76},{47,57,62,67,71,74},{45,55,60,67,76,79},{38,54,57,60,74,72},
    {40,55,59,66,71,67},{45,55,60,64,69,72},{41,57,60,64,77,76},{43,53,59,64,74,79},
}
local lastLine={
    {34,53,56,61,68,65},{41,53,56,63,72,68},{42,54,58,65,73,70},{37,56,60,65,72,77},
    {39,55,58,63,75,70},{46,56,61,65,73,68},{44,55,60,63,72,67},{41,55,57,63,69,72},
}

Radio.tracks={
    {name="Riverlight",bpm=80,duration=24,decay=1.75,beat=riverBeat},
    {name="Blue Tram",bpm=96,duration=20,decay=3.1,beat=tramBeat},
    {name="After Rain",bpm=64,duration=30,decay=1.25,beat=rainBeat},
    {name="South Pier",bpm=75,duration=25.6,decay=1.65,beat=phrase(harbor,{0,4,5,0,3,6,0,4})},
    {name="Lanterns",bpm=100,duration=19.2,decay=2.8,beat=phrase(lanterns,{5,0,3,6,0,4,5,6})},
    {name="Snow Line",bpm=60,duration=32,decay=1.45,beat=phrase(summit,{0,2,3,4,5,0,6,0})},
    {name="Quai Vert",bpm=72,duration=1920/72,decay=1.48,beat=phrase(pier,{3,0,6,0,4,0,5,4})},
    {name="Arcade",bpm=90,duration=1920/90,decay=2.65,beat=phrase(arcade,{0,5,3,4,6,3,0,6})},
    {name="Last Line",bpm=68,duration=1920/68,decay=1.22,beat=phrase(lastLine,{5,0,0,3,0,6,4,0})},
}

function Radio.new()
    return setmetatable({source=nil,volume=50,playing=false,paused=false,
        index=1,duration=Radio.tracks[1].duration,loop=false,shuffle=true,queue={},position=0,last=-1,
        voices={},bank=0,nextBeat=-1,blend=0,elapsed=0,waiting=0,failed=false},Radio)
end

function Radio:silence()
    for _,voice in self.voices do
        voice.sound:Stop()
        voice.gain=0
        voice.pending=false
    end
end

-- Дополнительное усиление и запас по суммарному пику двух банков.
function Radio:mix()
    local total=0
    for i,voice in self.voices do
        local current=(i>7)==(self.bank==7)
        voice.level=voice.gain*(if current then 1-self.blend else self.blend)
        total+=voice.level
    end
    local level=self.volume/100*1.72
    if total*level>0.94 then level=0.94/total end
    for _,voice in self.voices do
        local sound=voice.sound
        sound.Volume=voice.level*level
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
        table.clear(self.queue)
        self.bank,self.blend,self.nextBeat=0,0,-1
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
        for n=1,14 do
            local sound=Instance.new("Sound")
            sound.Name="Riverlight"..n
            sound.SoundId="rbxasset://sounds/volume_slider.ogg"
            sound.RollOffMode=Enum.RollOffMode.LinearSquare
            sound.RollOffMinDistance=3
            sound.RollOffMaxDistance=54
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

-- Перемотка сбрасывает оба банка, сохраняя состояние воспроизведения.
function Radio:seek(seconds)
    if not self.source then return end
    self:silence()
    self.position,self.last,self.elapsed=math.clamp(seconds,0,self.duration-0.001),-1,0
    self.bank,self.blend,self.nextBeat=0,0,-1
end

function Radio:rewind()
    self:seek(0)
end

function Radio:mode(shuffle,loop)
    self.shuffle,self.loop=shuffle,loop
    table.clear(self.queue)
    self:seek(self.position)
end

-- Прогноз следующего трека всегда совпадает с фактическим переходом.
function Radio:upcoming()
    if not self.shuffle then return self.index%#Radio.tracks+1 end
    if #self.queue==0 then
        for i=1,#Radio.tracks do
            if i~=self.index then table.insert(self.queue,i) end
        end
        for i=#self.queue,2,-1 do
            local j=math.random(i)
            self.queue[i],self.queue[j]=self.queue[j],self.queue[i]
        end
    end
    return self.queue[#self.queue]
end

function Radio:select(index)
    local track=Radio.tracks[index]
    if not self.source or not track then return end
    self:rewind()
    table.clear(self.queue)
    self.index,self.duration=index,track.duration
    self:play()
end

function Radio:note(index,pitch,gain)
    local voice=self.voices[self.playBank+index]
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
    local fade=if self.loop then 0 else 1.6
    while self.position>=self.duration do
        self.position+=fade-self.duration
        if not self.loop then
            for i=1,7 do
                local old=self.voices[self.bank+i]
                old.gain=0
                old.sound:Stop()
            end
            self.bank=7-self.bank
            self.index=self:upcoming()
            if self.shuffle then table.remove(self.queue) end
            self.duration=Radio.tracks[self.index].duration
        end
        self.last,self.nextBeat=self.nextBeat,-1
    end
    self.elapsed+=dt
    if self.elapsed<0.03 and self.last>=0 then return end
    local function playBank(track,bank,position,last)
        local beat=math.min(63,math.floor(position*64/track.duration))
        local decay=math.exp(-track.decay*self.elapsed)
        for i=1,7 do
            local voice=self.voices[bank+i]
            voice.gain*=decay
            if voice.gain<0.001 then voice.gain=0 end
        end
        if beat~=last then
            self.playBank=bank
            track.beat(self,math.floor(beat/8)+1,beat%8)
        end
        return beat
    end
    self.last=playBank(Radio.tracks[self.index],self.bank,self.position,self.last)
    local overlap=self.position-self.duration+fade
    self.blend=0
    if overlap>=0 and fade>0 then
        local t=overlap/fade
        self.blend=t*t*(3-2*t)
        self.nextBeat=playBank(Radio.tracks[self:upcoming()],7-self.bank,overlap,self.nextBeat)
    elseif self.nextBeat~=-1 then
        for i=1,7 do self.voices[7-self.bank+i].gain=0 end
        self.nextBeat=-1
    end
    self.elapsed=0
    self:mix()
end

return Radio
