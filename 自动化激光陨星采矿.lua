local os = require("os")
local component = require("component")
local sides = require("sides")
local thread = require("thread")
local event = require("event")

local orbTranserAddress = "" -- 填写宝珠对应的转运器地址
local sideOrb = sides.up    -- 用于获取气血宝珠对应的转运器方向

local chestTranserAddress = "" -- 填写坠星输入箱子对应的转运器地址
local chestSideInput = sides.up      -- 填写坠星输入箱子的方向
local chestSideOutput = sides.west   -- 填写坠星输出箱子(末影箱)的方向
local rsSideRitual = sides.west      -- 激活仪式的红石信号方向

local bloodOrbTranser       -- 存放气血宝珠的转运器对象
local fallManager           -- 存放管理坠星输入输出的转运器对象
local miner                 -- 存放激光陨星采矿场对象
local rsCompont             -- 红石IO端口

local currentprogress_pre = 0   -- 存储2tick前激光运行采矿场进度
local currentprogress = 0       -- 存储当前激光运行采矿场进度

local gpu = component.gpu
gpu.setViewport(32, 10)
gpu.setBackground(0x44b6ff) -- 背景颜色，可自行修改

function setMinerState(boolean)
    if miner.hasWork() ~= boolean then
        miner.setWorkAllowed(boolean)
    end
end

local function initF()

    -- 初始化gt机器
    for k,v in pairs(component.list()) do   
        if v == "gt_machine" then
            miner = component.proxy(k)
        end
    end
    
    -- 初始化宝珠获取
    bloodOrbTranser = component.proxy(orbTranserAddress)
    local item = bloodOrbTranser.getStackInSlot(sideOrb,1)
    if item == nil or item.orbTier == nil then
        print("宝珠未曾找到 或者 宝珠未绑定")
        return true
    end 

    -- 初始化坠星输入输出的转运器对象
    fallManager = component.proxy(chestTranserAddress)

    -- 初始化红石IO端口
    rsCompont = component.redstone

    return false
end

local function isEnoughLP()    -- 不能精确检测网络的全部LP 仅限宝珠的最大LP值
    local item = bloodOrbTranser.getStackInSlot(sideOrb,1)
    return item.networkEssence > item.maxNetworkEssence
end

local function getRutialItemSlot()
    local sourceChest = fallManager.getAllStacks(chestSideInput).getAll()
    for i=0,#sourceChest do
        if sourceChest[i].size ~= nil then
            return i+1
        end
    end
end

local function checkMachineDone()
    local working
    local mining
    
    if miner.hasWork() ~= true then
        print("激光陨星采矿场意外关闭，请检查供电")
        print("检查无误后，按回车键重新启动")
        io.read()
    end

    currentprogress_pre = miner.getWorkProgress()
    os.sleep(0.1)
    currentprogress = miner.getWorkProgress()
    if currentprogress == 0 and currentprogress_pre == 0 then
        mining = true
    else
        mining = false
    end

    return mining
end

function setMinerState(boolean)
    if miner.hasWork() ~= boolean then
        miner.setWorkAllowed(boolean)
    end
end

function checkLastMining()
    if checkMachineDone() ~= false then
        print("上次采矿尚未结束...")
        print("正在清理上次残余矿物...")
        while checkMachineDone() 
        do
            os.sleep(5)      -- 检测采矿机器是否完成工作的时间
        end
        print("残余矿物处理完成...")
        os.sleep(3)
        os.execute("cls")
        print("自动化激光陨星采矿已启动....")
    end
end

local function main()

    -- 初始化
    while initF()
    do
        os.sleep(1)
        os.execute("cls")
    end
    setMinerState(true)
    os.execute("cls")
    print("自动化激光陨星采矿已启动....")

    checkLastMining()

    while true 
    do
        checkLastMining()
        os.sleep(1)
        local itemSlot = getRutialItemSlot()
        if itemSlot ~= nil and isEnoughLP() then

            isEnableFalling = false

            print("执行仪式激活...")

            rsCompont.setOutput(rsSideRitual,15)

            os.sleep(3)         -- 三秒钟的等待时间

            rsCompont.setOutput(rsSideRitual,0)

            print("执行仪式物品转移...")

            fallManager.transferItem(chestSideInput,chestSideOutput,1,itemSlot,1)

            os.sleep(1)         -- 一秒钟的等待时间
            print("等待坠星下落...")

            for i=1,20 do       -- 等待坠星落下
                if checkMachineDone() ~= false then
                    print("开始采矿...")
                    break
                end
                os.sleep(1)
            end

            if checkMachineDone() == false then
                print("矿石未落下，请检查...")
                print("按回车继续...")
                io.read()
            end

            while checkMachineDone() 
            do
                os.sleep(3)      -- 3s循环
            end

            print("陨星仪式结束...")

            os.sleep(3)
            os.execute("cls")
            print("自动化激光陨星采矿已启动....")
        end
    end
end

function checkTheard() -- 伴随线程，负责ctrl+c的中断处理
	event.pull("interrupted")
end

thread.waitForAny({thread.create(main), thread.create(checkTheard)})
os.execute("cls")
os.exit(0)