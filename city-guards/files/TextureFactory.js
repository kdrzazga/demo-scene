class TextureFactory {
    constructor(scene) {
        this.scene = scene;
        this.width = 110;
        this.height = 110;
        this.detail = 2;
        this.painters = { ...new GuardPainter().painters, ...new GoblinPainter().painters, ...new TownPainter().painters,
            ...new VerminPainter().painters, ...new SewerDwellerPainter().painters };
    }

    createAll() {
        for (const [key, painter] of Object.entries(this.painters)) this.draw(key, painter);
    }

    draw(key, painter) {
        if (this.scene.textures.exists(key)) return;
        const width = this.width * this.detail;
        const height = this.height * this.detail;
        const rawKey = `${key}-raw`;
        const graphics = this.scene.make.graphics({ add: false }).setScale(this.detail);
        painter(graphics);
        graphics.generateTexture(rawKey, width, height);
        graphics.destroy();
        new FigureFinisher(this.scene.textures).finish(rawKey, key, width, height);
    }

    scaleFor(size) {
        return size / this.detail;
    }
}
