import SwiftUI
import UIKit

struct GameObject: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var speed: CGFloat
    var isStar: Bool
}

struct GameView: View {
    @AppStorage("highScore") private var highScore = 0
    @State private var score = 0
    @State private var playerX: CGFloat = 0
    @State private var objects: [GameObject] = []
    @State private var isPlaying = false
    @State private var isGameOver = false
    @State private var spawnCounter = 0

    private let timer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()
    private let playerSize: CGFloat = 44

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.05, green: 0.05, blue: 0.15), .black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                // Vật thể rơi (Thiên thạch đỏ & Sao vàng)
                ForEach(objects) { obj in
                    if obj.isStar {
                        Image(systemName: "star.fill")
                            .resizable()
                            .foregroundColor(.yellow)
                            .frame(width: obj.size, height: obj.size)
                            .shadow(color: .yellow, radius: 6)
                            .position(x: obj.x, y: obj.y)
                    } else {
                        Circle()
                            .fill(Color.red)
                            .frame(width: obj.size, height: obj.size)
                            .shadow(color: .red, radius: 8)
                            .position(x: obj.x, y: obj.y)
                    }
                }

                // Tàu người chơi
                if isPlaying {
                    Image(systemName: "paperplane.fill")
                        .resizable()
                        .foregroundColor(.cyan)
                        .rotationEffect(.degrees(-45))
                        .frame(width: playerSize, height: playerSize)
                        .shadow(color: .cyan, radius: 10)
                        .position(x: playerX, y: geo.size.height - 100)
                }

                // Bảng điểm
                VStack {
                    HStack {
                        Text("Điểm: \(score)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                        Spacer()
                        Text("Kỷ lục: \(highScore)")
                            .font(.headline)
                            .foregroundColor(.yellow)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    Spacer()
                }

                // Màn hình bắt đầu / Game Over
                if !isPlaying {
                    VStack(spacing: 20) {
                        Text(isGameOver ? "GAME OVER" : "NEON DODGE")
                            .font(.system(size: 40, weight: .black, design: .rounded))
                            .foregroundColor(isGameOver ? .red : .cyan)

                        if isGameOver {
                            Text("Điểm của bạn: \(score)")
                                .font(.title2)
                                .foregroundColor(.white)
                        } else {
                            Text("Kéo ngón tay để né thiên thạch đỏ\nvà thu thập sao vàng!")
                                .multilineTextAlignment(.center)
                                .foregroundColor(.gray)
                        }

                        Button(action: { startGame(width: geo.size.width) }) {
                            Text(isGameOver ? "CHƠI LẠI" : "BẮT ĐẦU")
                                .font(.title3.bold())
                                .foregroundColor(.black)
                                .padding(.horizontal, 40)
                                .padding(.vertical, 14)
                                .background(Color.cyan)
                                .cornerRadius(14)
                        }
                    }
                    .padding(30)
                    .background(Color.black.opacity(0.8))
                    .cornerRadius(20)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard isPlaying else { return }
                        let clampedX = min(max(value.location.x, playerSize / 2), geo.size.width - playerSize / 2)
                        playerX = clampedX
                    }
            )
            .onReceive(timer) { _ in
                guard isPlaying else { return }
                updateGame(size: geo.size)
            }
        }
    }

    private func startGame(width: CGFloat) {
        score = 0
        objects.removeAll()
        playerX = width / 2
        spawnCounter = 0
        isGameOver = false
        isPlaying = true
    }

    private func updateGame(size: CGSize) {
        spawnCounter += 1
        let spawnRate = max(14, 30 - score / 5)

        if spawnCounter >= spawnRate {
            spawnCounter = 0
            let isStar = Int.random(in: 1...5) == 1
            let objSize = isStar ? CGFloat(28) : CGFloat.random(in: 28...52)
            let speed = CGFloat.random(in: 4.5...7.5) + CGFloat(score) * 0.08
            let newObj = GameObject(
                x: CGFloat.random(in: objSize...(size.width - objSize)),
                y: -objSize,
                size: objSize,
                speed: speed,
                isStar: isStar
            )
            objects.append(newObj)
        }

        let playerY = size.height - 100
        var remaining: [GameObject] = []

        for var obj in objects {
            obj.y += obj.speed
            let distance = hypot(obj.x - playerX, obj.y - playerY)
            let hitRadius = (obj.size + playerSize) * 0.38

            if distance < hitRadius {
                if obj.isStar {
                    score += 5
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    continue
                } else {
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    if score > highScore { highScore = score }
                    isPlaying = false
                    isGameOver = true
                    return
                }
            }

            if obj.y < size.height + 50 {
                remaining.append(obj)
            } else if !obj.isStar {
                score += 1
            }
        }
        objects = remaining
    }
}
