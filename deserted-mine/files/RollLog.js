class RollLog {
    constructor(scene, x, y, width, height, lines) {
        this.height = height;
        this.top = y;
        this.styles = new TextStyles();
        this.lines = lines;
        this.maxLines = 60;
        this.scrolledBy = 0;
        this.text = scene.add.text(x, y + height, '', this.styles.make(13, this.styles.pale, {
            wordWrap: { width }, lineSpacing: 3
        })).setOrigin(0, 1);
        const visibleArea = scene.make.graphics({ add: false }).fillStyle(0xffffff).fillRect(x, y, width, height);
        this.text.setMask(visibleArea.createGeometryMask());
        scene.add.zone(x, y, width, height).setOrigin(0, 0).setInteractive()
            .on('wheel', (pointer, deltaX, deltaY) => this.scroll(-deltaY / 3));
        this.refresh();
    }

    add(line) {
        if (!line) return;
        this.lines.push(line);
        if (this.lines.length > this.maxLines) this.lines.shift();
        this.refresh();
    }

    refresh() {
        this.text.setText(this.lines);
        this.scrolledBy = 0;
        this.scroll(0);
    }

    scroll(distance) {
        const furthest = Math.max(0, this.text.height - this.height);
        this.scrolledBy = Phaser.Math.Clamp(this.scrolledBy + distance, 0, furthest);
        this.text.setY(this.top + this.height + this.scrolledBy);
    }
}
