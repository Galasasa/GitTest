import SwiftUI
import Combine

struct GameView: View {
    @StateObject private var gameEngine = GameEngine()
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 游戏背景
                Color.black.ignoresSafeArea()
                
                // 冲击波效果
                ForEach(gameEngine.shockwaves) { shockwave in
                    ShockwaveView(shockwave: shockwave)
                }
                
                // 粒子效果
                ForEach(gameEngine.particles) { particle in
                    ParticleView(particle: particle)
                }
                
                // 敌人
                ForEach(gameEngine.enemies) { enemy in
                    EnemyView(enemy: enemy)
                }
                
                // 子弹
                ForEach(gameEngine.bullets) { bullet in
                    BulletView(bullet: bullet)
                }
                
                // 玩家小球（带光晕效果）
                PlayerView(player: gameEngine.player)
                
                // 调试信息
                VStack {
                    Text("可用子弹: \(gameEngine.availableBullets)/\(gameEngine.maxBullets)")
                        .foregroundColor(.white)
                    Text("连击数: \(gameEngine.comboCount)")
                        .foregroundColor(gameEngine.comboCount >= 8 ? .yellow : .white)
                    Text("子弹数量: \(gameEngine.bullets.count)")
                        .foregroundColor(.white)
                    Text("敌人数量: \(gameEngine.enemies.count)")
                        .foregroundColor(.white)
                    Text("粒子数量: \(gameEngine.particles.count)")
                        .foregroundColor(.white)
                    Text("冲击波数量: \(gameEngine.shockwaves.count)")
                        .foregroundColor(.white)
                    Text("玩家速度: \(String(format: "%.2f", gameEngine.player.velocity.dx)), \(String(format: "%.2f", gameEngine.player.velocity.dy))")
                        .foregroundColor(.white)
                }
                .padding()
            }
            .onAppear {
                gameEngine.setupGameArea(size: geometry.size)
            }
            .onTapGesture { location in
                gameEngine.fireBullet(at: location)
            }
        }
    }
}

// 玩家视图（苹果液态玻璃效果）
struct PlayerView: View {
    let player: Player
    
    var body: some View {
        ZStack {
            // 阴影效果（悬浮感）
            Circle()
                .fill(Color.black.opacity(0.3))
                .frame(width: 50, height: 50)
                .offset(y: 10)
                .blur(radius: 8)
            
            // 外层光晕（液态玻璃的发光效果）
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.blue.opacity(0.4),
                            Color.blue.opacity(0.1),
                            Color.clear
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: 35
                    )
                )
                .frame(width: 70, height: 70)
                .blur(radius: 15)
            
            // 主玻璃球体（液态玻璃效果）
            Circle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.blue.opacity(0.8),
                            Color.blue.opacity(0.6),
                            Color.blue.opacity(0.4)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 45, height: 45)
                .overlay(
                    // 高光效果（玻璃反光）
                    Circle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.white.opacity(0.4),
                                    Color.clear
                                ]),
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )
                        .frame(width: 20, height: 20)
                        .offset(x: -8, y: -8)
                )
                .overlay(
                    // 边框（玻璃边缘）
                    Circle()
                        .stroke(Color.white.opacity(0.3), lineWidth: 1)
                )
                .shadow(color: Color.blue.opacity(0.3), radius: 10, x: 0, y: 5)
        }
        .position(player.position)
    }
}

// 子弹视图
struct BulletView: View {
    let bullet: Bullet
    
    var body: some View {
        Circle()
            .fill(Color.red)
            .frame(width: 8, height: 8)
            .position(bullet.position)
            .overlay(
                Circle()
                    .stroke(Color.yellow, lineWidth: 1)
            )
    }
}

// 敌人视图
struct EnemyView: View {
    let enemy: Enemy
    
    var body: some View {
        ZStack {
            // 空心圆：只在预生成阶段显示
            if enemy.isPreview {
                Circle()
                    .stroke(Color.green.opacity(0.7), lineWidth: 2)
                    .frame(width: 30, height: 30) // 固定大小
            }
            
            // 实心圆：在正式生成阶段显示
            if !enemy.isPreview {
                Circle()
                    .fill(Color.green)
                    .frame(width: enemy.currentSize, height: enemy.currentSize)
            }
        }
        .position(enemy.position)
    }
}

// 粒子视图
struct ParticleView: View {
    let particle: Particle
    
    var body: some View {
        Circle()
            .fill(Color.green.opacity(particle.opacity))
            .frame(width: 6, height: 6)
            .position(particle.position)
    }
}

// 冲击波视图
struct ShockwaveView: View {
    let shockwave: Shockwave
    
    var body: some View {
        ZStack {
            // 冲击波内部填充（半透明）
            Circle()
                .fill(shockwave.color.opacity(0.5))
                .frame(width: shockwave.radius * 2, height: shockwave.radius * 2)
            
            // 冲击波外圈描边
            Circle()
                .stroke(shockwave.color.opacity(0.5), lineWidth: 3)
                .frame(width: shockwave.radius * 2, height: shockwave.radius * 2)
        }
        .position(shockwave.position)
        .scaleEffect(shockwave.scale)
        .opacity(shockwave.opacity)
    }
}

class GameEngine: ObservableObject {
    @Published var player = Player()
    @Published var bullets: [Bullet] = []
    @Published var enemies: [Enemy] = []
    @Published var particles: [Particle] = []
    @Published var shockwaves: [Shockwave] = []
    
    // 子弹管理
    let maxBullets = 7
    @Published var availableBullets = 7
    private var lastShotTime: TimeInterval = 0
    private var bulletReplenishTimer: Timer?
    
    // 连击系统
    @Published var comboCount = 0
    @Published var maxCombo = 0
    
    private var gameArea: CGRect = .zero
    private var timer: Timer?
    private var enemySpawnTimer: Timer?
    private var lastEnemySpawnTime: TimeInterval = 0
    
    func setupGameArea(size: CGSize) {
        gameArea = CGRect(origin: .zero, size: size)
        player.position = CGPoint(x: size.width / 2, y: size.height / 2)
        
        // 启动游戏循环
        timer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { [weak self] _ in
            self?.update()
        }
        
        // 启动敌人生成计时器
        enemySpawnTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.spawnEnemiesIfNeeded()
        }
        
        // 启动子弹补充计时器
        bulletReplenishTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.replenishBulletsIfNeeded()
        }
    }
    
    func fireBullet(at target: CGPoint) {
        // 检查是否有可用子弹
        if availableBullets <= 0 {
            return
        }
        
        let bulletDirection = CGVector(
            dx: target.x - player.position.x,
            dy: target.y - player.position.y
        ).normalized()
        
        // 创建子弹
        let bullet = Bullet(
            position: player.position,
            velocity: bulletDirection * 500 // 子弹速度
        )
        bullets.append(bullet)
        
        // 减少可用子弹数量
        availableBullets -= 1
        lastShotTime = Date().timeIntervalSince1970
        
        // 应用后坐力（叠加而非替代）
        let recoilForce = bulletDirection * -100 // 后坐力大小
        player.velocity = player.velocity + recoilForce
    }
    
    private func spawnEnemiesIfNeeded() {
        let currentTime = Date().timeIntervalSince1970
        
        // 每10秒生成3-5个敌人
        if currentTime - lastEnemySpawnTime >= 10.0 {
            let enemyCount = Int.random(in: 3...5)
            
            for _ in 0..<enemyCount {
                let enemy = Enemy(
                    position: CGPoint(
                        x: CGFloat.random(in: 50...gameArea.width - 50),
                        y: CGFloat.random(in: 50...gameArea.height - 50)
                    ),
                    spawnTime: currentTime + Double.random(in: 0...2.0) // 随机延迟0-2秒
                )
                enemies.append(enemy)
            }
            
            lastEnemySpawnTime = currentTime
        }
    }
    
    private func replenishBulletsIfNeeded() {
        let currentTime = Date().timeIntervalSince1970
        
        // 停止射击后0.5秒开始补充子弹
        if currentTime - lastShotTime >= 0.5 && availableBullets < maxBullets {
            // 每1秒补充一个子弹
            if currentTime - lastShotTime >= 1.5 {
                availableBullets = min(availableBullets + 1, maxBullets)
                lastShotTime = currentTime - 0.5 // 重置计时器，继续补充
            }
        }
    }
    
    private func update() {
        // 更新玩家位置
        player.position = player.position + player.velocity * (1.0/60.0)
        
        // 应用摩擦力（更长的减速时间）
        player.velocity = player.velocity * 0.995
        
        // 速度上限为150
        if player.velocity.magnitude > 150 {
            player.velocity = player.velocity.normalized() * 150
        }
        
        // 边界检查与反弹
        let playerRadius: CGFloat = 20
        if player.position.x < playerRadius {
            player.position.x = playerRadius
            player.velocity.dx = -player.velocity.dx * 0.8
        }
        if player.position.x > gameArea.width - playerRadius {
            player.position.x = gameArea.width - playerRadius
            player.velocity.dx = -player.velocity.dx * 0.8
        }
        if player.position.y < playerRadius {
            player.position.y = playerRadius
            player.velocity.dy = -player.velocity.dy * 0.8
        }
        if player.position.y > gameArea.height - playerRadius {
            player.position.y = gameArea.height - playerRadius
            player.velocity.dy = -player.velocity.dy * 0.8
        }
        
        // 更新子弹位置并检查碰撞
        bullets = bullets.compactMap { bullet in
            var updatedBullet = bullet
            updatedBullet.position = updatedBullet.position + updatedBullet.velocity * (1.0/60.0)
            
            // 检查子弹是否飞出屏幕
            if updatedBullet.position.x < -50 || updatedBullet.position.x > gameArea.width + 50 ||
               updatedBullet.position.y < -50 || updatedBullet.position.y > gameArea.height + 50 {
                // 子弹飞出屏幕，检测是否为空枪
                checkForEmptyShot()
                return nil
            }
            
            // 检查子弹与敌人碰撞（只对正式生成的敌人进行碰撞检测）
            for (index, enemy) in enemies.enumerated() {
                // 只对正式生成的敌人进行碰撞检测（排除预生成阶段的空心圆）
                // 空心圆（isPreview = true）不可被打击
                if !enemy.isPreview && enemy.isActive {
                    let distance = sqrt(
                        pow(updatedBullet.position.x - enemy.position.x, 2) +
                        pow(updatedBullet.position.y - enemy.position.y, 2)
                    )
                    
                    if distance < 25 { // 碰撞检测距离
                        // 更新连击计数
                        updateCombo()
                        
                        // 创建粒子效果
                        createParticles(from: enemy.position, direction: updatedBullet.velocity.normalized())
                        
                        // 检查是否需要创建冲击波（8连击以上）
                        if comboCount >= 8 {
                            createShockwave(at: enemy.position, direction: updatedBullet.velocity.normalized())
                        }
                        
                        // 移除敌人
                        enemies.remove(at: index)
                        
                        // 移除子弹
                        return nil
                    }
                }
            }
            
            return updatedBullet
        }
        
        // 更新敌人动画
        for index in enemies.indices {
            var enemy = enemies[index]
            let currentTime = Date().timeIntervalSince1970
            let spawnProgress = currentTime - enemy.spawnTime
            
            if spawnProgress < 1.5 {
                // 预生成动画：前1.5秒空心圆从小变大（速度加倍）
                let animationProgress = min(spawnProgress / 1.5, 1.0)
                enemy.currentSize = 5 + 25 * animationProgress // 从5到30
            } else if spawnProgress < 3.0 {
                // 保持预生成状态1.5秒，空心圆固定为30
                enemy.currentSize = 30
            } else if spawnProgress < 4.5 {
                // 正式生成动画：3-4.5秒实心圆从小变大（速度加倍）
                if enemy.isPreview {
                    enemy.isPreview = false // 切换到实心圆
                    enemy.currentSize = 0 // 从0开始变大
                }
                let animationProgress = min((spawnProgress - 3.0) / 1.5, 1.0)
                enemy.currentSize = 30 * animationProgress // 从0到30
            } else {
                // 4.5秒后正式生成完成
                if !enemy.isActive {
                    enemy.isActive = true
                    enemy.currentSize = 30 // 最终大小
                }
            }
            
            enemies[index] = enemy
        }
        
// 更新冲击波
shockwaves = shockwaves.compactMap { shockwave in
    var updatedShockwave = shockwave
    let currentTime = Date().timeIntervalSince1970
    let lifeTime = currentTime - shockwave.spawnTime
    
    // 冲击波透明度逐渐降低
    updatedShockwave.opacity = 1.0 - CGFloat(lifeTime / 0.5)
    
    // 更新冲击波缩放效果（散开动画）
    updatedShockwave.scale = 1.0 + CGFloat(lifeTime / 0.5) * 2.0
    
    // 每帧都检测碰撞（散开过程中持续检测）
    checkShockwaveCollisions(shockwave: updatedShockwave)
    
    return updatedShockwave
}
        
        // 移除持续时间超过0.5秒的冲击波
        shockwaves.removeAll { shockwave in
            let lifeTime = Date().timeIntervalSince1970 - shockwave.spawnTime
            return lifeTime > 0.5
        }
        
        // 更新粒子
        particles = particles.compactMap { particle in
            var updatedParticle = particle
            
            // 更新位置
            updatedParticle.position = updatedParticle.position + updatedParticle.velocity * (1.0/60.0)
            
            // 检查粒子是否碰到屏幕边缘
            var didBounce = false
            if updatedParticle.position.x < 3 {
                updatedParticle.position.x = 3
                updatedParticle.velocity.dx = -updatedParticle.velocity.dx * 0.5 // 反弹后速度变慢
                didBounce = true
            }
            if updatedParticle.position.x > gameArea.width - 3 {
                updatedParticle.position.x = gameArea.width - 3
                updatedParticle.velocity.dx = -updatedParticle.velocity.dx * 0.5
                didBounce = true
            }
            if updatedParticle.position.y < 3 {
                updatedParticle.position.y = 3
                updatedParticle.velocity.dy = -updatedParticle.velocity.dy * 0.5
                didBounce = true
            }
            if updatedParticle.position.y > gameArea.height - 3 {
                updatedParticle.position.y = gameArea.height - 3
                updatedParticle.velocity.dy = -updatedParticle.velocity.dy * 0.5
                didBounce = true
            }
            
            // 记录反弹时间
            if didBounce && !updatedParticle.hasBounced {
                updatedParticle.hasBounced = true
                updatedParticle.bounceTime = Date().timeIntervalSince1970
            }
            
            // 更新不透明度（从开始散开的一瞬间就开始降低）
            let currentTime = Date().timeIntervalSince1970
            let lifeTime = currentTime - particle.spawnTime
            
            // 透明度降低速率：100%每1.5秒
            let fadeRate: CGFloat = 1.0 / 1.5 // 每秒降低的透明度比例
            updatedParticle.opacity = max(0, 1.0 - CGFloat(lifeTime) * fadeRate)
            
            // 如果粒子反弹过，检查是否在0.5秒内消失
            if let bounceTime = updatedParticle.bounceTime {
                let timeSinceBounce = currentTime - bounceTime
                if timeSinceBounce > 0.5 {
                    return nil // 反弹后0.5秒消失
                }
            }
            
            // 如果粒子完全透明，移除
            if updatedParticle.opacity <= 0 {
                return nil
            }
            
            return updatedParticle
        }
    }
    
    private func updateCombo() {
        // 无时间限制，只要击中敌人就连击数+1
        comboCount += 1
        
        // 更新最大连击数
        if comboCount > maxCombo {
            maxCombo = comboCount
        }
    }
    
    private func checkForEmptyShot() {
        // 空枪重置连击数
        if comboCount > 0 {
            comboCount = 0
        }
    }
    
    private func createShockwave(at position: CGPoint, direction: CGVector) {
        let shockwaveRadius: CGFloat = 30 * 3 // 3个敌人直径
        let shockwave = Shockwave(
            position: position,
            radius: shockwaveRadius,
            spawnTime: Date().timeIntervalSince1970,
            color: .red // 冲击波颜色与子弹颜色一致
        )
        shockwaves.append(shockwave)
        
        // 注意：冲击波碰撞检测将在下一个游戏循环的update()中进行
    }
    
    private func checkShockwaveCollisions(shockwave: Shockwave) {
        var enemiesToRemove: [Int] = []
        
        for (index, enemy) in enemies.enumerated() {
            // 只对正式生成的敌人进行碰撞检测
            // 空心圆（isPreview = true）不可被打击
            if !enemy.isPreview {
                let distance = sqrt(
                    pow(shockwave.position.x - enemy.position.x, 2) +
                    pow(shockwave.position.y - enemy.position.y, 2)
                )
                
                // 冲击波碰撞检测：冲击波半径 + 敌人半径
                if distance < shockwave.radius + 15 {
                    // 计算粒子方向（从冲击波圆心指向被击碎敌人）
                    let direction = CGVector(
                        dx: enemy.position.x - shockwave.position.x,
                        dy: enemy.position.y - shockwave.position.y
                    ).normalized()
                    
                    // 创建粒子效果（不触发连击计数）
                    createParticles(from: enemy.position, direction: direction, isShockwave: true)
                    
                    // 标记要移除的敌人
                    enemiesToRemove.append(index)
                }
            }
        }
        
        // 一次性移除所有被冲击波击碎的敌人
        for index in enemiesToRemove.sorted(by: >) {
            enemies.remove(at: index)
        }
    }
    
    private func createParticles(from position: CGPoint, direction: CGVector, isShockwave: Bool = false) {
        let particleCount = isShockwave ? 15 : 30 // 冲击波产生的粒子数量减半
        let spreadAngle: CGFloat = isShockwave ? .pi : .pi / 3 // 冲击波产生360度粒子
        
        for _ in 0..<particleCount {
            // 扇形分布
            let angleOffset = CGFloat.random(in: -spreadAngle/2...spreadAngle/2)
            let baseAngle = atan2(direction.dy, direction.dx)
            let finalAngle = baseAngle + angleOffset
            
            // 随机速度（快速散开）
            let speed = CGFloat.random(in: 300...600)
            let particleDirection = CGVector(
                dx: cos(finalAngle) * speed,
                dy: sin(finalAngle) * speed
            )
            
            let particle = Particle(
                position: position,
                velocity: particleDirection,
                spawnTime: Date().timeIntervalSince1970,
                hasBounced: false
            )
            particles.append(particle)
        }
    }
}

// 数据结构
struct Player {
    var position: CGPoint = .zero
    var velocity: CGVector = .zero
}

struct Bullet: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGVector
}

struct Enemy: Identifiable {
    let id = UUID()
    var position: CGPoint
    var spawnTime: TimeInterval
    var isActive: Bool = false
    var currentSize: CGFloat = 5 // 初始小圆圈大小
    var isPreview: Bool = true // 是否为预生成状态（空心圆圈）
}

struct Particle: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGVector
    var opacity: CGFloat = 1.0
    let spawnTime: TimeInterval
    var hasBounced: Bool
    var bounceTime: TimeInterval? = nil
}

struct Shockwave: Identifiable {
    let id = UUID()
    var position: CGPoint
    var radius: CGFloat
    var opacity: CGFloat = 1.0
    var scale: CGFloat = 1.0
    let spawnTime: TimeInterval
    let color: Color // 冲击波颜色
}

// 数学扩展
extension CGVector {
    var magnitude: CGFloat {
        return sqrt(dx * dx + dy * dy)
    }
    
    func normalized() -> CGVector {
        let mag = magnitude
        guard mag > 0 else { return .zero }
        return CGVector(dx: dx / mag, dy: dy / mag)
    }
    
    static func * (vector: CGVector, scalar: CGFloat) -> CGVector {
        return CGVector(dx: vector.dx * scalar, dy: vector.dy * scalar)
    }
    
    static func + (lhs: CGVector, rhs: CGVector) -> CGVector {
        return CGVector(dx: lhs.dx + rhs.dx, dy: lhs.dy + rhs.dy)
    }
}

extension CGPoint {
    static func + (lhs: CGPoint, rhs: CGVector) -> CGPoint {
        return CGPoint(x: lhs.x + rhs.dx, y: lhs.y + rhs.dy)
    }
}

struct ContentView: View {
    var body: some View {
        GameView()
    }
}

#Preview {
    ContentView()
}
