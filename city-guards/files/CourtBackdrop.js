class CourtBackdrop {
    constructor(scene, stage, bottom) {
        this.scene = scene;
        this.stage = stage;
        this.width = 1280;
        this.bottom = bottom;
        this.floorTop = 392;
        this.graphics = scene.add.graphics();
        stage.add(this.graphics);
        this.paintHall();
        this.paintWindow(300);
    }

    paintHall() {
        this.graphics.fillGradientStyle(0x2a2d32, 0x2a2d32, 0x555a62, 0x555a62, 1).fillRect(0, 0, this.width, this.floorTop);
        this.graphics.fillStyle(0x24272c);
        for (let row = 0; row < 10; row++) {
            this.graphics.fillRect(0, row * 40, this.width, 2);
            for (let x = row % 2 * 50; x < this.width; x += 100) this.graphics.fillRect(x, row * 40, 2, 40);
        }
        this.graphics.fillStyle(0x3e4248).fillRect(0, this.floorTop, this.width, this.bottom - this.floorTop);
        this.graphics.fillStyle(0x64686f);
        for (const x of [90, 560, 1200]) this.graphics.fillRect(x - 22, 0, 44, this.floorTop).fillRect(x - 32, this.floorTop - 16, 64, 16);
    }

    paintWindow(x) {
        this.graphics.fillStyle(0x15171a).fillRect(x - 100, 110, 200, 170);
        this.graphics.fillGradientStyle(0x8a929c, 0x8a929c, 0xb8bcc0, 0xb8bcc0, 1).fillRect(x - 92, 118, 184, 154);
        this.graphics.fillStyle(0x2c2622).fillRect(x - 62, 236, 124, 8).fillRect(x - 50, 244, 6, 28).fillRect(x + 44, 244, 6, 28)
            .fillRect(x + 28, 146, 7, 90).fillRect(x - 14, 146, 49, 6).fillRect(x - 12, 152, 2, 34);
        this.graphics.fillStyle(0x15171a).fillRect(x - 2, 110, 4, 170);
    }

    addBench(x) {
        const bench = this.scene.add.graphics();
        this.stage.add(bench);
        bench.fillStyle(0x3a2c22).fillRect(x - 130, 330, 260, 130);
        bench.fillStyle(0x4c3a2c).fillRect(x - 140, 320, 280, 16).fillRect(x - 110, 350, 100, 90).fillRect(x + 10, 350, 100, 90);
    }
}
