-- Riverlight, 80 BPM. Партии сняты с оригинальной записи для CoinFarm.
-- Встроенный тон регулятора громкости служит сэмплом. Сторонних треков нет.
local Radio={}
Radio.__index=Radio
local chords={
    {41,53,57,60,64,72}, {43,55,58,60,62,65},
    {41,53,57,60,64,72}, {43,55,58,60,62,65},
    {46,53,58,62,65,69}, {46,53,58,62,65,69},
    {41,53,57,60,64,67}, {43,55,58,60,62,65},
}
local step=0.375
Radio.duration=64*step

function Radio.new()
    return setmetatable({source=nil,volume=50,playing=false,paused=false,
        loop=true,position=0,last=-1,voices={},elapsed=0,waiting=0,failed=false},Radio)
end

function Radio:silence()
    for _,voice in self.voices do
        voice.sound:Stop()
        voice.gain=0
    end
end

function Radio:sync(source,volume,paused)
    if source~=self.source then
        for _,voice in self.voices do voice.sound:Destroy() end
        self.voices={}
        self.source=source
        self.position,self.last,self.playing=0,-1,false
        self.failed=false
    end
    self.volume=volume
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
            sound.RollOffMinDistance=7
            sound.RollOffMaxDistance=32
            sound.Volume=0
            local eq=Instance.new("EqualizerSoundEffect")
            eq.HighGain=-14
            eq.MidGain=-2
            eq.Parent=sound
            sound.Parent=self.source
            self.voices[n]={sound=sound,gain=0}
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
    self.position,self.last=0,-1
end

function Radio:note(index,pitch,gain)
    local voice=self.voices[index]
    local sound=voice.sound
    voice.gain=gain
    sound.PlaybackSpeed=2^((pitch-69)/12)
    sound.Volume=gain*self.volume/100
    sound.TimePosition=0
    sound:Play()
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
    if self.position>=Radio.duration then
        self.position%=Radio.duration
        self.last=-1
        if not self.loop then self:stop(); self:rewind(); return end
    end
    local beat=math.floor(self.position/step)
    if self.last~=beat then
        self.last=beat
        local chord=chords[math.floor(beat/8)+1]
        local sub=beat%8
        if sub==0 then
            self:note(1,chord[1],0.46)
            for i=2,5 do self:note(i,chord[i],0.15) end
        elseif sub==2 or sub==6 then
            self:note(6,chord[3],0.105)
        elseif sub==4 then
            self:note(1,chord[1],0.24)
            self:note(7,chord[6],0.17)
        elseif sub==7 and beat%16==15 then
            self:note(6,chord[5],0.075)
        end
    end
    self.elapsed+=dt
    if self.elapsed<0.035 then return end
    local decay=math.exp(-2.15*self.elapsed)
    self.elapsed=0
    for _,voice in self.voices do
        if voice.gain>0 then
            voice.gain*=decay
            if voice.gain<0.001 then voice.gain=0 end
            voice.sound.Volume=voice.gain*self.volume/100
        end
    end
end

return Radio
