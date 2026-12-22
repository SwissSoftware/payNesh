-- One floor plan per installation (change add-floor-plan, design D1). Sizes and positions are grid cells.
CREATE TABLE floor_plan (
    id     SMALLINT PRIMARY KEY CHECK (id = 1),
    width  SMALLINT NOT NULL DEFAULT 30,
    height SMALLINT NOT NULL DEFAULT 20
);

INSERT INTO floor_plan (id) VALUES (1);

-- A table's place on the plan: all columns null (not placed) or all set. Deleting the table removes its place;
-- an inactive table keeps it.
ALTER TABLE dining_table
    ADD COLUMN plan_x     SMALLINT,
    ADD COLUMN plan_y     SMALLINT,
    ADD COLUMN plan_w     SMALLINT,
    ADD COLUMN plan_h     SMALLINT,
    ADD COLUMN plan_shape VARCHAR(10) CHECK (plan_shape IN ('ROUND', 'RECT')),
    ADD CONSTRAINT dining_table_plan_all_or_none CHECK (
        (plan_x IS NULL AND plan_y IS NULL AND plan_w IS NULL AND plan_h IS NULL AND plan_shape IS NULL)
        OR (plan_x IS NOT NULL AND plan_y IS NOT NULL AND plan_w IS NOT NULL AND plan_h IS NOT NULL
            AND plan_shape IS NOT NULL));

-- A group's zone on the plan, all or none.
ALTER TABLE table_group
    ADD COLUMN plan_x SMALLINT,
    ADD COLUMN plan_y SMALLINT,
    ADD COLUMN plan_w SMALLINT,
    ADD COLUMN plan_h SMALLINT,
    ADD CONSTRAINT table_group_plan_all_or_none CHECK (
        (plan_x IS NULL AND plan_y IS NULL AND plan_w IS NULL AND plan_h IS NULL)
        OR (plan_x IS NOT NULL AND plan_y IS NOT NULL AND plan_w IS NOT NULL AND plan_h IS NOT NULL));

-- Decoration: walls, bar counter, entrance, and text labels.
CREATE TABLE floor_plan_element (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kind VARCHAR(10) NOT NULL CHECK (kind IN ('WALL', 'BAR', 'ENTRANCE', 'LABEL')),
    x    SMALLINT    NOT NULL,
    y    SMALLINT    NOT NULL,
    w    SMALLINT    NOT NULL,
    h    SMALLINT    NOT NULL,
    text VARCHAR(40)
);
