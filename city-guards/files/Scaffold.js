class Scaffold {
    constructor(scene, stage) {
        this.graphics = scene.add.graphics();
        this.left = 430;
        this.right = 850;
        this.top = 398;
        this.front = 420;
        this.bottom = 488;
        this.wood = 0x7a5530;
        this.darkWood = 0x523820;
        this.rope = 0xc8b078;
        stage.add(this.graphics);
        this.paintGallows();
        this.paintPlatform();
        this.paintSteps();
    }

    paintGallows() {
        this.graphics.fillStyle(this.darkWood).fillRect(452, 190, 16, this.top - 180).fillRect(452, 190, 150, 14);
        this.graphics.lineStyle(9, this.darkWood).lineBetween(464, 246, 512, 200);
        this.graphics.lineStyle(4, this.rope).lineBetween(584, 204, 584, 252);
        this.graphics.lineStyle(2, this.rope).lineBetween(584, 252, 579, 262).lineBetween(584, 252, 589, 263).lineBetween(584, 252, 584, 265);
    }

    paintPlatform() {
        const width = this.right - this.left;
        this.graphics.fillStyle(this.wood).fillRect(this.left, this.top, width, this.front - this.top);
        this.graphics.fillStyle(this.darkWood).fillRect(this.left, this.front, width, this.bottom - this.front);
        this.graphics.lineStyle(2, 0x3a2614);
        for (let x = this.left + 35; x < this.right; x += 35) this.graphics.lineBetween(x, this.top, x, this.bottom);
        this.graphics.lineBetween(this.left, this.front, this.right, this.front);
    }

    paintSteps() {
        for (let step = 0; step < 3; step++) {
            const top = this.front + step * 23;
            this.graphics.fillStyle(this.wood).fillRect(this.right, top, 22 + step * 20, 7);
            this.graphics.fillStyle(this.darkWood).fillRect(this.right, top + 7, 22 + step * 20, 16);
        }
    }
}
