# 开发计划

## 任务1：天赋系统

### 1.1 在game\_data.xlsx中创建「天赋配置」sheet

* 字段：id, 名称, 描述模板, 参数1名, 参数1值, 参数2名, 参数2值

* 模仿塔罗牌配置的格式

### 1.2 修改generate\_game\_configs.py

* 添加读取「天赋配置」sheet的逻辑

* 生成talent\_config.json

### 1.3 创建talent\_state.gd

* 模仿tarot\_state.gd

* 集中管理天赋的累积状态和标志

* 提供to\_dict/from\_dict序列化方法

### 1.4 创建talent\_system.gd

* 模仿tarot\_system.gd

* 管理天赋的获取、效果计算

* 与TarotSystem类似的架构

### 1.5 修改DataManager

* 加载talent\_config.json

* 提供查询接口

## 任务2：刷怪规则修改（池子保底机制）

### 2.1 修改map\_system.gd

* 移除原有的normal\_kill\_index顺序刷怪逻辑

* 实现新的池子机制：

  * 记录当前最高可刷等级max\_spawn\_level（初始为1）

  * 打死x级怪物后，建立池子{x1...x(max\_spawn\_level+1)}

  * 抽出不放回，未抽到最高等级则额外投放一个最高等级

  * 抽到最高等级时，max\_spawn\_level+1，重新建立池子

  * 打死x9后解锁Boss挑战（保持原有逻辑）

### 2.2 状态持久化

* 池子状态需要保存/加载

* 在GameManager中处理

## 任务3：更新AI README

* 添加天赋系统文档

* 更新刷怪规则说明

