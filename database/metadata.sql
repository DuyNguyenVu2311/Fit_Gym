-- Đọc metadata của mọi bảng (cột, khóa, CHECK, chỉ mục, khóa ngoại) dưới dạng JSON.
-- Chạy: python database/sinh_tu_dien_du_lieu.py (script tự gọi sqlcmd với file này).
SET NOCOUNT ON;
SELECT (
SELECT
  t.name AS bang,
  (SELECT SUM(p.rows) FROM sys.partitions p WHERE p.object_id=t.object_id AND p.index_id IN (0,1)) AS soDong,
  (SELECT c.column_id AS stt, c.name AS cot, ty.name AS kieu, c.max_length AS dai, c.precision AS p, c.scale AS s,
          c.is_nullable AS nullable, c.is_identity AS laIdentity,
          dc.definition AS macDinh,
          CASE WHEN EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id=ic.object_id AND i.index_id=ic.index_id
                            WHERE i.is_primary_key=1 AND ic.object_id=t.object_id AND ic.column_id=c.column_id) THEN 1 ELSE 0 END AS pk,
          (SELECT TOP 1 OBJECT_NAME(fkc.referenced_object_id)+'.'+COL_NAME(fkc.referenced_object_id,fkc.referenced_column_id)
             FROM sys.foreign_key_columns fkc WHERE fkc.parent_object_id=t.object_id AND fkc.parent_column_id=c.column_id) AS fk
     FROM sys.columns c JOIN sys.types ty ON ty.user_type_id=c.user_type_id
     LEFT JOIN sys.default_constraints dc ON dc.object_id=c.default_object_id
     WHERE c.object_id=t.object_id ORDER BY c.column_id FOR JSON PATH, INCLUDE_NULL_VALUES) AS cots,
  (SELECT cc.name AS ten, cc.definition AS dk FROM sys.check_constraints cc WHERE cc.parent_object_id=t.object_id FOR JSON PATH) AS checks,
  (SELECT i.name AS ten, i.is_unique AS uniq, i.is_primary_key AS pk, i.type_desc AS loai, i.filter_definition AS loc,
          STUFF((SELECT ','+COL_NAME(ic.object_id,ic.column_id)+CASE WHEN ic.is_included_column=1 THEN '(inc)' ELSE '' END
                 FROM sys.index_columns ic WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id ORDER BY ic.key_ordinal, ic.index_column_id FOR XML PATH('')),1,1,'') AS cotIdx
     FROM sys.indexes i WHERE i.object_id=t.object_id AND i.type>0 FOR JSON PATH) AS idx,
  (SELECT fk.name AS ten, OBJECT_NAME(fk.referenced_object_id) AS bangCha, fk.delete_referential_action_desc AS xoa,
          STUFF((SELECT ','+COL_NAME(fkc.parent_object_id,fkc.parent_column_id) FROM sys.foreign_key_columns fkc WHERE fkc.constraint_object_id=fk.object_id FOR XML PATH('')),1,1,'') AS cotCon
     FROM sys.foreign_keys fk WHERE fk.parent_object_id=t.object_id FOR JSON PATH) AS fks
FROM sys.tables t
WHERE t.is_ms_shipped=0
ORDER BY t.name
FOR JSON PATH) AS j;
