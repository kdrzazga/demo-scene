class Dice {
    constructor(random = Math.random) {
        this.random = random;
        this.faces = ['attack', 'heal', 'red', 'blue', 'energy', 'special'];
    }

    toss() {
        return this.faces[Math.floor(this.random() * this.faces.length)];
    }
}
