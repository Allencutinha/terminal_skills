# ink render test

Open with `ink ink-test.md`. For each section, note: **renders** / **raw text** / **blank**.

## 1. PNG image
![gradient](gradient.png)

## 2. SVG image
![robotaxi](car.svg)

## 3. Math
Inline: $E = mc^2$ and $\sigma = \sqrt{\frac{1}{N}\sum (x_i-\mu)^2}$

Block:

$$
\text{ADE} = \frac{1}{N}\sum_{t=1}^{N} \lVert \hat{p}_t - p_t \rVert_2
$$

## 4. Mermaid
```mermaid
graph LR
  Sensors --> Perception --> Planning --> Control
```

## 5. Table, task list, code
| topic | Hz |
|-------|----|
| /lidar/points | 10 |
| /localization/pose | 50 |

- [x] headings
- [ ] math

```cpp
auto pts = filter_points(cloud, 80.0f);
```

## 6. ASCII diagram
```
Sensors ─► Perception ─► Planning ─► Control
```
