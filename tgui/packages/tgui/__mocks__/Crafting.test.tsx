import { afterEach, beforeEach, describe, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, resetStore, store } from '../events/store';
import { Crafting } from '../interfaces/Crafting';

const data = {
  busy: false,
  icons: { rods: 'rodSprite', grate: 'grateSprite', wool: 'woolSprite' },
  available: { rods: 3 },
  blocked: { grate: 'Missing skill' },
  recipes: [
    {
      id: 'rods',
      category: 'Construction',
      title: 'Metal Rod',
      variants: [
        {
          id: 'rods',
          ingredients: '1 × steel sheet',
          tool: 'hammer',
          sprite: 'rods',
          yield: 2,
          time: 0,
        },
      ],
    },
    {
      id: 'grate',
      category: 'Flooring',
      title: 'Grate',
      variants: [
        {
          id: 'grate',
          ingredients: '4 × metal rod',
          tool: 'lit welding tool',
          sprite: 'grate',
          skills: 'Mechanical Engineering (Trained)',
          yield: 1,
          time: 1,
        },
      ],
    },
    {
      id: 'wool',
      category: 'Tools',
      title: 'Steel Wool',
      variants: [
        {
          id: 'wool',
          ingredients: '5 × steel sheet',
          tool: 'sharp tool',
          sprite: 'wool',
          yield: 1,
          time: 10,
        },
      ],
    },
  ],
};

const chair = {
  id: 'steel',
  title: 'Chair',
  category: 'Furniture',
  variants: [
    {
      id: 'steel',
      material: 'Steel',
      ingredients: '1 × steel sheet',
      tool: 'wrench',
      sprite: 'rods',
      yield: 1,
      time: 0,
    },
    {
      id: 'aluminium',
      material: 'Aluminium',
      ingredients: '1 × aluminium sheet',
      tool: 'wrench',
      sprite: 'grate',
      yield: 1,
      time: 1,
    },
  ],
};

describe('Crafting', () => {
  const sendAct = spyOn(actions, 'sendAct');

  beforeEach(() => {
    sendAct.mockClear();
    store.set(gameDataAtom, data);
  });

  afterEach(() => {
    cleanup();
    resetStore();
  });

  it('groups recipes by product and sends the selected batch count', () => {
    render(<Crafting />);
    expect(screen.queryByText('Grate')).toBeTruthy();
    expect(screen.queryByText(/Steel \(/)).toBeNull();
    expect(screen.queryByText(/Metal Rod \(/)).toBeNull();
    fireEvent.click(screen.getByText(/Construction \(1\)/));
    expect(screen.getByText('Metal Rod')).toBeTruthy();
    expect(screen.queryByText('Steel Wool')).toBeNull();
    expect(screen.queryByText('Grate')).toBeNull();
    fireEvent.click(screen.getByText('Max'));
    fireEvent.click(screen.getByText('Craft ×6'));
    expect(sendAct).toHaveBeenCalledWith('craft', { id: 'rods', quantity: 3 });
  });

  it('loads more recipes as the list scrolls and resets on filter changes', () => {
    const recipes = Array.from({ length: 85 }, (_, index) => {
      const id = String(index + 1);
      return {
        ...chair,
        id,
        title: `Chair ${id}`,
        variants: [{ ...chair.variants[0], id }],
      };
    });
    store.set(gameDataAtom, { ...data, recipes, available: { '85': 1 } });
    render(<Crafting />);
    const panel = screen.getByText('Chair 1').closest('.Section__content')!;
    Object.defineProperties(panel, {
      clientHeight: { value: 500 },
      scrollHeight: { value: 3000 },
    });
    expect(screen.queryByText(/Show more/)).toBeNull();
    fireEvent.scroll(panel, { target: { scrollTop: 100 } });
    expect(screen.queryByText('Chair 41')).toBeNull();
    fireEvent.scroll(panel, { target: { scrollTop: 2100 } });
    expect(screen.getByText('Chair 80')).toBeTruthy();
    expect(screen.queryByText('Chair 85')).toBeNull();
    fireEvent.scroll(panel, { target: { scrollTop: 2500 } });
    expect(screen.getByText('Chair 85')).toBeTruthy();
    expect(panel.scrollTop).toBe(2500);
    fireEvent.click(screen.getByText('Craftable only'));
    expect(panel.scrollTop).toBe(0);
    expect(screen.getByText('Chair 85')).toBeTruthy();
    expect(screen.queryByText('Chair 1')).toBeNull();
    fireEvent.click(screen.getByText('Craftable only'));
    expect(screen.getByText('Chair 1')).toBeTruthy();
    expect(screen.queryByText('Chair 41')).toBeNull();
  });

  it('keeps material searches within the selected product category', () => {
    render(<Crafting />);
    fireEvent.click(screen.getByText(/Tools \(1\)/));
    const search = screen.getByPlaceholderText(
      'Search recipes, materials and tools',
    );
    fireEvent.input(search, { target: { value: 'steel sheet' } });
    expect(screen.getByText('Steel Wool')).toBeTruthy();
    expect(screen.queryByText('Metal Rod')).toBeNull();
    fireEvent.click(screen.getByText(/All \(2\)/));
    expect(screen.getByText('Metal Rod')).toBeTruthy();
    expect(screen.getByText('Steel Wool')).toBeTruthy();
    expect(screen.queryByText('Grate')).toBeNull();
  });

  it('counts and pins a product once and crafts the selected material', async () => {
    store.set(gameDataAtom, {
      ...data,
      available: { steel: 1, aluminium: 1 },
      recipes: [chair],
    });
    render(<Crafting />);
    expect(screen.getByText('Furniture (1)')).toBeTruthy();
    fireEvent.click(screen.getByLabelText('Pin Chair'));
    fireEvent.click(screen.getByText('Steel'));
    fireEvent.click(await screen.findByText('Aluminium'));
    fireEvent.click(screen.getByText(/Pinned \(1\)/));
    expect(screen.getByText('1 × aluminium sheet')).toBeTruthy();
    expect(screen.getByText('wrench')).toBeTruthy();
    fireEvent.click(screen.getByText('Craft ×1'));
    expect(sendAct).toHaveBeenCalledWith('craft', {
      id: 'aluminium',
      quantity: 1,
    });
  });

  it('keeps missing tool feedback on the recipe and out of the material list', async () => {
    store.set(gameDataAtom, {
      ...data,
      available: {},
      blocked: { steel: 'Missing tool', aluminium: 'Missing tool' },
      recipes: [chair],
    });
    render(<Crafting />);
    fireEvent.click(screen.getByText('Steel'));
    const option = await screen.findByText('Aluminium');
    expect(screen.getAllByText('Missing tool')).toHaveLength(1);
    fireEvent.click(option);
    expect(screen.getByText('1 × aluminium sheet')).toBeTruthy();
    expect(screen.getByText('wrench')).toBeTruthy();
    expect(screen.getByText('Missing tool')).toBeTruthy();
  });

  it('prefers craftable variants and searches across all materials', () => {
    store.set(gameDataAtom, {
      ...data,
      available: { aluminium: 1 },
      blocked: { steel: 'Missing tool' },
      recipes: [chair],
    });
    render(<Crafting />);
    expect(screen.getByText('1 × aluminium sheet')).toBeTruthy();
    const search = screen.getByPlaceholderText(
      'Search recipes, materials and tools',
    );
    fireEvent.input(search, { target: { value: 'steel chair' } });
    expect(screen.getByText('1 × steel sheet')).toBeTruthy();
    fireEvent.click(screen.getByText('Missing tool'));
    expect(sendAct).not.toHaveBeenCalled();
    fireEvent.click(screen.getByText('Craftable only'));
    expect(screen.queryByText('Chair')).toBeNull();
    fireEvent.input(search, { target: { value: '' } });
    expect(screen.getByText('Chair')).toBeTruthy();
    expect(screen.getByText('1 × aluminium sheet')).toBeTruthy();
  });

  it('updates recipe checks without listing nearby inventory when moving', async () => {
    const empty = { ...data, available: {}, blocked: {}, recipes: [chair] };
    store.set(gameDataAtom, empty);
    const { rerender } = render(<Crafting />);
    fireEvent.click(screen.getByText('Furniture (1)'));
    expect(screen.getByText('Missing parts')).toBeTruthy();
    store.set(gameDataAtom, {
      ...empty,
      blocked: { aluminium: 'Missing tool' },
    });
    rerender(<Crafting />);
    expect(await screen.findByText('Aluminium')).toBeTruthy();
    expect(screen.queryByText('In reach')).toBeNull();
    expect(screen.getByText('Missing tool')).toBeTruthy();
    expect(screen.getByText('wrench')).toBeTruthy();
    expect(screen.getByTitle('Materials in reach')).toBeTruthy();
    store.set(gameDataAtom, empty);
    rerender(<Crafting />);
    expect(await screen.findByText('Missing parts')).toBeTruthy();
    expect(screen.queryByTitle('Materials in reach')).toBeNull();
  });

  it('shows the tool and disables crafting when it is missing', () => {
    store.set(gameDataAtom, {
      ...data,
      available: {},
      blocked: { rods: 'Missing tool' },
    });
    render(<Crafting />);
    expect(screen.getByAltText('Metal Rod').getAttribute('src')).toBe(
      'data:image/png;base64,rodSprite',
    );
    expect(screen.getByText('1 × steel sheet')).toBeTruthy();
    expect(screen.getByText('hammer')).toBeTruthy();
    expect(screen.queryByText(/\(kept\)/)).toBeNull();
    fireEvent.click(screen.getByText('Missing tool'));
    expect(sendAct).not.toHaveBeenCalled();
    fireEvent.click(screen.getByText('Craftable only'));
    expect(screen.queryByText('Metal Rod')).toBeNull();
  });

  it('searches the separate tools field', () => {
    render(<Crafting />);
    const search = screen.getByPlaceholderText(
      'Search recipes, materials and tools',
    );
    fireEvent.input(search, { target: { value: 'welding' } });
    expect(screen.queryByText('Metal Rod')).toBeNull();
    expect(screen.getByText('Grate')).toBeTruthy();
    expect(screen.getByText('Tools')).toBeTruthy();
    expect(screen.getByText('Skills')).toBeTruthy();
    expect(screen.getByText('Mechanical Engineering (Trained)')).toBeTruthy();
    expect(screen.getByText('Materials')).toBeTruthy();
  });

  it('filters by availability and pins unavailable recipes without crafting', () => {
    render(<Crafting />);
    fireEvent.click(screen.getByLabelText('Pin Steel Wool'));
    fireEvent.click(screen.getByText(/Pinned \(1\)/));
    fireEvent.click(screen.getByText('Missing parts'));
    expect(sendAct).not.toHaveBeenCalled();
    fireEvent.click(screen.getByText('Craftable only'));
    expect(screen.queryByText('Steel Wool')).toBeNull();
  });
});
