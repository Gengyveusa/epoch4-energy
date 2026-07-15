interface Props {
  scores: { label: string; score: number }[];
  size?: number;
}

// SVG radar mirroring the iOS Canvas version (idea #4).
export function SystemRadar({ scores, size = 300 }: Props) {
  const center = size / 2;
  const radius = center - 46;
  const count = Math.max(scores.length, 3);

  const angleFor = (i: number) => -Math.PI / 2 + (2 * Math.PI * i) / count;
  const point = (i: number, r: number) => ({
    x: center + r * Math.cos(angleFor(i)),
    y: center + r * Math.sin(angleFor(i)),
  });

  const rings = [1, 2, 3, 4].map((ring) => {
    const r = (radius * ring) / 4;
    const pts = Array.from({ length: count }, (_, i) => {
      const p = point(i, r);
      return `${p.x},${p.y}`;
    }).join(" ");
    return <polygon key={ring} points={pts} fill="none" stroke="#24382f" strokeWidth={1} />;
  });

  const spokes = scores.map((_, i) => {
    const p = point(i, radius);
    return <line key={i} x1={center} y1={center} x2={p.x} y2={p.y} stroke="#24382f" strokeWidth={1} />;
  });

  const shapePts = scores
    .map((s, i) => {
      const p = point(i, radius * Math.max(0.04, s.score));
      return `${p.x},${p.y}`;
    })
    .join(" ");

  return (
    <svg viewBox={`0 0 ${size} ${size}`} width="100%" role="img" aria-label="Systemic radar of how oral signals reach body systems">
      {rings}
      {spokes}
      <polygon points={shapePts} fill="rgba(46,155,127,0.28)" stroke="#2e9b7f" strokeWidth={2} />
      {scores.map((s, i) => {
        const dot = point(i, radius * Math.max(0.04, s.score));
        const label = point(i, radius + 22);
        const cos = Math.cos(angleFor(i));
        const anchor = cos > 0.3 ? "start" : cos < -0.3 ? "end" : "middle";
        return (
          <g key={i}>
            <circle cx={dot.x} cy={dot.y} r={3.5} fill="#2e9b7f" />
            <text x={label.x} y={label.y} fontSize={11} fill="#9db3a8" textAnchor={anchor} dominantBaseline="middle">
              {s.label}
            </text>
          </g>
        );
      })}
    </svg>
  );
}
