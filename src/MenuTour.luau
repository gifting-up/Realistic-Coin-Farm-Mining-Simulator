-- Четыре независимых операторских плана в координатах личного города.
-- Часы показа существуют только на клиенте. Во время склейки камера меняет
-- позицию под непрозрачным кадром, не пролетая через стены или перекрытия.
local MenuTour={}
local v=Vector3.new
local function smooth(t)
    return t*t*(3-2*t)
end
function MenuTour.new(route,fade)
    local elapsed=0
    local yaw=0
    local function resize(panel,width,height)
        -- Сдвигаем оптическую ось так, чтобы объект был в центре свободной части.
        yaw=math.atan(math.tan(math.rad(26))*math.min(panel,width)/math.max(1,height))
    end
    local function time()
        -- На третьем плане T1 проходит по прямой от Hof к Ufer.
        local at=elapsed%40
        -- На первых планах также используем движущийся участок расписания.
        -- Возврат к началу перегона скрыт переходом между домом и улицей.
        return if at<20 then route.dwell+2+at else route.dwell+5+(at-20)*0.9
    end
    local function step(dt,camera,spawn)
        elapsed+=dt
        local at=elapsed%40
        local t=at%10
        local f=smooth(t/10)
        local transition=math.min(10-t,if elapsed<1 then 1 else t)
        fade.Visible=transition<0.6
        if fade.Visible then fade.BackgroundTransparency=smooth(math.clamp((transition-0.06)/0.54,0,1)) end
        if not camera then return end
        local eye,subject
        if at<10 then
            eye=v(1.1-3.5*f,7.3-0.7*f,-2.1+f)
            subject=v(-6.3,5.1,-9.6)
        elseif at<20 then
            eye=v(-1.9+3.1*f,6.6-0.65*f,21.8)
            subject=v(2.8,4,33.2)
        elseif at<30 then
            local car=route.poseAt(time(),"T1").Position
            eye=car+v(-16.5,13-3*f,-16+6*f)
            subject=car+v(0,3.8,0)
        else
            local boat=route.poseAt(time(),1).Position
            eye=boat+v(13-8*f,12,-18)
            subject=boat+v(0,2.1,0)
        end
        local origin=spawn-v(0,0.05,3)
        camera.CameraType=Enum.CameraType.Scriptable
        camera.FieldOfView=52
        camera.Focus=CFrame.new(origin+subject)
        camera.CFrame=CFrame.lookAt(origin+eye,origin+subject)*CFrame.Angles(0,yaw,0)
    end
    local function stop()
        elapsed=0
        fade.Visible=false
    end
    stop()
    return {resize=resize,step=step,stop=stop,time=time}
end
return MenuTour
