import { Confetti } from '@/components/modals/confetti/Confetti'

// Draws one paper at its fastest spin for a few seconds at the given refresh
// rate, and returns how many times a second it flashes between its light
// front and its dark back.
function paperFlashesPerSecond(framesPerSecond: number): number {
  const seconds = 3
  const colors: string[] = []
  const context = {
    fillStyle: '',
    clearRect: jest.fn(),
    beginPath: jest.fn(),
    moveTo: jest.fn(),
    lineTo: jest.fn(),
    closePath: jest.fn(),
    fill() {
      colors.push(this.fillStyle)
    },
  }
  const canvas = {
    width: 500,
    height: 500,
    offsetWidth: 500,
    offsetHeight: 500,
    getContext: () => context,
  } as unknown as HTMLCanvasElement

  const confetti = new Confetti(canvas, {
    speed: 30,
    confettiPaperCount: 1,
    confettiRibbonCount: 0,
    scaleConfettiCount: false,
    colorPairs: [['#ffd200', '#b06c00']],
  })

  for (let frame = 0; frame <= seconds * framesPerSecond; frame++) {
    confetti.render((frame * 1000) / framesPerSecond)
  }

  const changes = colors.filter((color, i) => i > 0 && color !== colors[i - 1])
  return changes.length / 2 / seconds
}

beforeEach(() => {
  // The highest rotation speed a paper can get
  jest.spyOn(Math, 'random').mockReturnValue(0.999)
  jest.spyOn(window, 'requestAnimationFrame').mockReturnValue(0)
})

afterEach(() => {
  jest.restoreAllMocks()
})

test('papers flash no more than three times a second', () => {
  expect(paperFlashesPerSecond(60)).toBeLessThanOrEqual(3)
  expect(paperFlashesPerSecond(120)).toBeLessThanOrEqual(3)
})

test('papers spin at the same speed at any refresh rate', () => {
  expect(paperFlashesPerSecond(120)).toBeCloseTo(paperFlashesPerSecond(60), 0)
})
